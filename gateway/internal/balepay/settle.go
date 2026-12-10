package balepay

import (
	"context"
	"fmt"

	"github.com/keyhmoham/aseman/gateway/internal/store"
)

// creditedUnits is how much of a payment is already in the wallet, in ledger units.
func creditedUnits(p *store.Payment) int64 {
	var n int64
	for _, part := range p.Settlement {
		if part.State == "done" {
			n += part.Units
		}
	}
	return n
}

// settle turns a verified payment into credits in the buyer's Decillion wallet.
//
// The plan is written to the payment record *before* each gift card charge and
// every charge carries a fixed ref, so a crash, a timeout or a retry can never
// credit twice: Decillion answers a repeated ref with the original charge. If
// one card cannot cover the amount, the rest comes from the next.
//
// complete=false with a reason means credits are still owed (no stock on the
// cards). An error is a retryable failure; progress made so far is already saved.
func settle(ctx context.Context, p *store.Payment, cards *pool, save func(context.Context, store.Payment) error) (complete bool, reason string, err error) {
	// Each pass finishes, settles a part, or teaches the pool something about a card, so this bound is generous.
	for guard := 0; guard < cards.count()*3+3; guard++ {
		owed := p.Units - creditedUnits(p)
		if owed <= 0 {
			return true, "", nil
		}
		idx := -1
		for i, part := range p.Settlement {
			if part.State == "planned" {
				idx = i
				break
			}
		}
		if idx < 0 {
			id, amount, ok := cards.choose(owed)
			if !ok {
				return false, "the gift cards cannot cover this purchase", nil
			}
			p.Settlement = append(p.Settlement, store.SettlementPart{
				Ref: fmt.Sprintf("bale:%s:%d", p.ID, len(p.Settlement)), CardID: id, Units: amount, State: "planned",
			})
			if err := save(ctx, *p); err != nil {
				return false, "", err
			}
			idx = len(p.Settlement) - 1
		}
		part := p.Settlement[idx]
		out, err := cards.charge(ctx, part.CardID, p.Account, part.Units, part.Ref)
		if err != nil {
			return false, "", err
		}
		state := "failed"
		if out == charged {
			state = "done"
		}
		p.Settlement[idx].State = state
		if err := save(ctx, *p); err != nil {
			return false, "", err
		}
	}
	return false, "settlement did not converge", nil
}
