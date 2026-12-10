package balepay

import (
	"context"
	"errors"
	"io"
	"log/slog"
	"sync"
	"testing"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/store"
)

const (
	acct  = "0000000000000001aaaaaaaaaaaaaaaa"
	other = "0000000000000001bbbbbbbbbbbbbbbb"
)

func quiet() *slog.Logger { return slog.New(slog.NewTextHandler(io.Discard, nil)) }

// fakeCards behaves like Decillion's giftcard_charge: a ref is idempotent,
// a card that is short refuses, a code nobody can spend is a 404.
type fakeCards struct {
	mu      sync.Mutex
	stock   map[string]int64 // code -> units left
	refs    map[string]int64 // ref -> amount credited
	wallets map[string]int64 // user -> units credited
	calls   int
	down    int // fail this many calls with an outage
}

func newCards(stock map[string]int64) *fakeCards {
	return &fakeCards{stock: stock, refs: map[string]int64{}, wallets: map[string]int64{}}
}

func (f *fakeCards) Charge(_ context.Context, code, user string, amount int64, ref string) (Charged, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.calls++
	if f.down > 0 {
		f.down--
		return Charged{}, &UpstreamError{Status: 503, Message: "unreachable", Retryable: true}
	}
	left, ok := f.stock[code]
	if !ok {
		return Charged{}, &UpstreamError{Status: 404, Message: "gift card not found"}
	}
	if got, seen := f.refs[ref]; seen {
		return Charged{Remaining: left, Charged: got, Replayed: true}, nil
	}
	if amount > left {
		return Charged{}, &UpstreamError{Status: 402, Code: "FINANCE", Message: "the gift card does not have that much left"}
	}
	f.stock[code] = left - amount
	f.refs[ref] = amount
	f.wallets[user] += amount
	return Charged{Remaining: left - amount, Charged: amount}, nil
}

func (f *fakeCards) wallet(user string) int64 {
	f.mu.Lock()
	defer f.mu.Unlock()
	return f.wallets[user]
}

// fakeBale records what the bot did and hands out queued updates.
type fakeBale struct {
	mu       sync.Mutex
	invoices []Invoice
	texts    []sent
	answers  []answered
	queue    []Update
	offsets  []int64
	nextMsg  int64
	invErr   error
	meErr    error
	pollErr  error
}

type sent struct {
	Chat int64
	Text string
}
type answered struct {
	ID  string
	OK  bool
	Why string
}

func (f *fakeBale) GetMe(context.Context) (User, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.meErr != nil {
		return User{}, f.meErr
	}
	return User{ID: 1, IsBot: true, Username: "aseman_pay_bot"}, nil
}

func (f *fakeBale) GetUpdates(ctx context.Context, offset int64, _, _ int) ([]Update, error) {
	f.mu.Lock()
	f.offsets = append(f.offsets, offset)
	err := f.pollErr
	var out []Update
	for _, u := range f.queue {
		if u.UpdateID >= offset {
			out = append(out, u)
		}
	}
	f.mu.Unlock()
	if err != nil {
		return nil, err
	}
	if len(out) == 0 {
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-time.After(2 * time.Millisecond):
		}
	}
	return out, nil
}

func (f *fakeBale) SendMessage(_ context.Context, chat int64, text string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.texts = append(f.texts, sent{chat, text})
	return nil
}

func (f *fakeBale) SendInvoice(_ context.Context, inv Invoice) (Message, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.invErr != nil {
		return Message{}, f.invErr
	}
	f.invoices = append(f.invoices, inv)
	f.nextMsg++
	return Message{MessageID: 1000 + f.nextMsg, Chat: Chat{ID: inv.ChatID}}, nil
}

func (f *fakeBale) AnswerPreCheckoutQuery(_ context.Context, id string, ok bool, why string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.answers = append(f.answers, answered{id, ok, why})
	return nil
}

func (f *fakeBale) lastText() string {
	f.mu.Lock()
	defer f.mu.Unlock()
	if len(f.texts) == 0 {
		return ""
	}
	return f.texts[len(f.texts)-1].Text
}

func (f *fakeBale) invoiceCount() int {
	f.mu.Lock()
	defer f.mu.Unlock()
	return len(f.invoices)
}

func (f *fakeBale) lastAnswer(t *testing.T) answered {
	t.Helper()
	f.mu.Lock()
	defer f.mu.Unlock()
	if len(f.answers) == 0 {
		t.Fatal("the bot answered no pre-checkout query")
	}
	return f.answers[len(f.answers)-1]
}

// flakyLedger fails the next N saves, like a database that blinks.
type flakyLedger struct {
	*store.Store
	mu      sync.Mutex
	fails   int // fail this many saves...
	okFirst int // ...after this many have succeeded
}

func (l *flakyLedger) SavePayment(ctx context.Context, p store.Payment) error {
	l.mu.Lock()
	if l.okFirst > 0 {
		l.okFirst--
	} else if l.fails > 0 {
		l.fails--
		l.mu.Unlock()
		return errors.New("the database blinked")
	}
	l.mu.Unlock()
	return l.Store.SavePayment(ctx, p)
}

// clock is a time the test moves.
type clock struct {
	mu sync.Mutex
	t  time.Time
}

func (c *clock) now() time.Time { c.mu.Lock(); defer c.mu.Unlock(); return c.t }
func (c *clock) add(d time.Duration) {
	c.mu.Lock()
	c.t = c.t.Add(d)
	c.mu.Unlock()
}

type rig struct {
	svc   *Service
	bale  *fakeBale
	cards *fakeCards
	st    *store.Store
	led   *flakyLedger
	clk   *clock
	ctx   context.Context
}

func testConfig() *Config {
	return &Config{
		BotToken: "111:bot-secret-token", PayToken: "WALLET-pay-secret-token", APIURL: "https://tapi.example",
		DecillionKey: "dk_live_secret", GiftCards: []string{"GC-AAAA", "GC-BBBB"},
		TomanPerCredit: 1000, PackCredits: []int64{500, 1000}, TTL: 30 * time.Minute,
	}
}

// 1 credit = 10,000 units, so a 500-credit pack is 5,000,000 units.
func newRig(t *testing.T, stock map[string]int64) *rig {
	t.Helper()
	if stock == nil {
		stock = map[string]int64{"GC-AAAA": 100_000_000, "GC-BBBB": 100_000_000}
	}
	clk := &clock{t: time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)}
	st := store.NewMemory()
	led := &flakyLedger{Store: st}
	bale, cards := &fakeBale{}, newCards(stock)
	svc := New(testConfig(), Deps{Store: led, Bale: bale, Cards: cards, Log: quiet(), Now: clk.now})
	svc.sleep = func(ctx context.Context, d time.Duration) { clk.add(d); time.Sleep(time.Millisecond) }
	svc.setBot("aseman_pay_bot")
	return &rig{svc: svc, bale: bale, cards: cards, st: st, led: led, clk: clk, ctx: context.Background()}
}

// start is a buyer (Bale user 77, private chat 77) sending the bot some text.
func (r *rig) say(t *testing.T, user, msgID int64, text string) {
	t.Helper()
	err := r.svc.HandleUpdate(r.ctx, Update{UpdateID: msgID, Message: &Message{
		MessageID: msgID, From: &User{ID: user}, Chat: Chat{ID: user, Type: "private"}, Text: text}})
	if err != nil {
		t.Fatal(err)
	}
}

func (r *rig) preCheckout(user int64, payload string, amount int64) answered {
	r.svc.HandleUpdate(r.ctx, Update{PreCheckoutQuery: &PreCheckoutQuery{ID: "q1", From: User{ID: user}, Currency: "IRR", TotalAmount: amount, InvoicePayload: payload}}) //nolint:errcheck
	f := r.bale
	f.mu.Lock()
	defer f.mu.Unlock()
	return f.answers[len(f.answers)-1]
}

func (r *rig) paid(user int64, payload string, amount int64, charge string) error {
	return r.svc.HandleUpdate(r.ctx, Update{Message: &Message{From: &User{ID: user}, Chat: Chat{ID: user, Type: "private"},
		SuccessfulPayment: &SuccessfulPayment{Currency: "IRR", TotalAmount: amount, InvoicePayload: payload, ChargeID: charge, ProviderChargeID: "p-" + charge}}})
}

// checkout buys the 500-credit pack and has the buyer open the bot with the code.
func (r *rig) invoiced(t *testing.T, user int64) store.Payment {
	t.Helper()
	co, err := r.svc.Checkout(r.ctx, acct, "c500")
	if err != nil {
		t.Fatal(err)
	}
	r.say(t, user, 10, "/start "+co.StartURL[len(co.StartURL)-8:])
	p, ok, _ := r.st.Payment(r.ctx, co.Payment.ID)
	if !ok || p.Status != store.PaymentInvoiced {
		t.Fatalf("want an invoiced payment, got %+v", p)
	}
	return p
}
