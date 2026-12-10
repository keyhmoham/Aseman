package balepay

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"log/slog"
	"sync"
)

// pool is the gift cards Decillion issued to the account that sells credits.
// Each paid purchase is spent from them: Decillion credits the buyer's wallet and
// takes the same amount off the card, so the stock of credits for sale is exactly
// what is left on the cards.
//
// The API reports a card's balance only after a charge, so the pool learns it as
// it goes. A card's hint is its last known remainder, "lessThan n" when n was
// refused, or unknown.
type pool struct {
	mu    sync.Mutex
	cards []*card
	api   Cards
	log   *slog.Logger
}

// What the pool knows of a card's balance.
type hint int

const (
	hintUnknown hint = iota // never charged: it may hold anything
	hintRemain              // remain is the last known remainder
	hintBounded             // an amount was refused, so the card holds less than it: probe before asking for more
)

type card struct {
	id       string
	code     string
	hint     hint
	remain   int64 // valid when hint is hintRemain
	disabled bool
}

func newPool(codes []string, api Cards, log *slog.Logger) *pool {
	p := &pool{api: api, log: log}
	for _, c := range codes {
		p.cards = append(p.cards, &card{id: cardID(c), code: c})
	}
	return p
}

func (p *pool) count() int { return len(p.cards) }

// cardID is a stable, non-reversible name for a code, safe to keep in records and logs.
func cardID(code string) string {
	h := sha256.Sum256([]byte(code))
	return hex.EncodeToString(h[:])[:10]
}

// choose says which card to spend next and how much to ask of it; ok is false
// when no card can be asked. It prefers one card that can pay it all, and
// otherwise takes what a card has, one card at a time.
func (p *pool) choose(units int64) (id string, amount int64, ok bool) {
	p.mu.Lock()
	defer p.mu.Unlock()
	var open []*card
	for _, c := range p.cards {
		if !c.disabled && !(c.hint == hintRemain && c.remain == 0) {
			open = append(open, c)
		}
	}
	for _, c := range open {
		if c.hint == hintUnknown || (c.hint == hintRemain && c.remain >= units) {
			return c.id, units, true
		}
	}
	if len(open) == 0 {
		return "", 0, false
	}
	c := open[0]
	// A known remainder is taken whole; a refused amount is probed with one unit to learn the remainder.
	if c.hint == hintRemain {
		return c.id, min(c.remain, units), true
	}
	return c.id, 1, true
}

type chargeOutcome int

const (
	charged chargeOutcome = iota
	insufficient
	unusable
)

// charge spends amount of one card onto user, idempotent on ref. Anything but
// the three outcomes (an outage, a bad request) is returned as an error for the
// caller to retry.
func (p *pool) charge(ctx context.Context, id, user string, amount int64, ref string) (chargeOutcome, error) {
	p.mu.Lock()
	var c *card
	for _, x := range p.cards {
		if x.id == id {
			c = x
		}
	}
	p.mu.Unlock()
	if c == nil {
		return unusable, nil
	}
	res, err := p.api.Charge(ctx, c.code, user, amount, ref)
	p.mu.Lock()
	defer p.mu.Unlock()
	switch {
	case err == nil:
		c.hint, c.remain = hintRemain, res.Remaining
		if res.Remaining < 1_000_000 {
			p.log.Warn("a gift card is running low: add another and restart", "card", c.id, "remaining_units", res.Remaining)
		}
		return charged, nil
	case isInsufficient(err):
		// A one-unit probe refused means the card is empty; a bigger refusal only bounds it.
		if amount <= 1 {
			c.hint, c.remain = hintRemain, 0
		} else {
			c.hint = hintBounded
		}
		return insufficient, nil
	case isUnusable(err):
		c.disabled = true
		p.log.Error("a gift card cannot be spent by this key: check ASEMAN_BALE_GIFT_CARD_CODES", "card", c.id, "error", err)
		return unusable, nil
	}
	return 0, err
}
