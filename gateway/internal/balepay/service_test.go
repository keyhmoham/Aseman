package balepay

import (
	"context"
	"errors"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/store"
)

const buyer int64 = 77

func TestPacksAreSetByTheServer(t *testing.T) {
	packs := BuildPacks(1000, []int64{1000, 500, 500})
	if len(packs) != 2 || packs[0].ID != "c500" || packs[1].ID != "c1000" {
		t.Fatalf("%+v", packs)
	}
	p := packs[0]
	if p.PriceToman != 500_000 || p.PriceRial != 5_000_000 || p.Units != 5_000_000 {
		t.Fatalf("a 500-credit pack at 1000 Toman: %+v", p)
	}
}

func TestACheckoutNeverTakesAPriceFromTheClient(t *testing.T) {
	r := newRig(t, nil)
	if _, err := r.svc.Checkout(r.ctx, acct, "c1"); !errors.Is(err, ErrUnknownPack) {
		t.Fatalf("an invented pack must be refused, got %v", err)
	}
	co, err := r.svc.Checkout(r.ctx, acct, "c500")
	if err != nil {
		t.Fatal(err)
	}
	if co.Payment.PriceToman != 500_000 || co.Payment.Credits != 500 || co.Payment.Status != "pending" {
		t.Fatalf("%+v", co.Payment)
	}
	if !strings.HasPrefix(co.StartURL, "https://ble.ir/aseman_pay_bot?start=") || co.BotURL != "https://ble.ir/aseman_pay_bot" {
		t.Fatalf("links: %q %q", co.BotURL, co.StartURL)
	}
	if param := strings.SplitN(co.StartURL, "start=", 2)[1]; len(co.Code) != 9 || co.Code[4] != '-' || len(param) != 8 || strings.Contains(param, "-") {
		t.Fatalf("the shown code is XXXX-XXXX and the link's is the same without the dash: %q %q", co.Code, co.StartURL)
	}
}

func TestCheckoutBeforeTheBotIsKnownIsNotReady(t *testing.T) {
	r := newRig(t, nil)
	r.svc.setBot("")
	if _, err := r.svc.Checkout(r.ctx, acct, "c500"); !errors.Is(err, ErrNotReady) {
		t.Fatalf("got %v", err)
	}
}

func TestAskingAgainForTheSamePackReusesTheOpenPayment(t *testing.T) {
	r := newRig(t, nil)
	a, _ := r.svc.Checkout(r.ctx, acct, "c500")
	b, _ := r.svc.Checkout(r.ctx, acct, "c500")
	if a.Payment.ID != b.Payment.ID || a.Code != b.Code {
		t.Fatal("a second tap must not open a second payment")
	}
	c, _ := r.svc.Checkout(r.ctx, acct, "c1000")
	d, _ := r.svc.Checkout(r.ctx, other, "c500")
	if c.Payment.ID == a.Payment.ID || d.Payment.ID == a.Payment.ID {
		t.Fatal("another pack or another account is another payment")
	}
}

func TestStatusIsOnlyForTheOwner(t *testing.T) {
	r := newRig(t, nil)
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	if v, err := r.svc.Status(r.ctx, acct, co.Payment.ID); err != nil || v.Status != "pending" {
		t.Fatalf("%+v %v", v, err)
	}
	if _, err := r.svc.Status(r.ctx, other, co.Payment.ID); !errors.Is(err, ErrNotFound) {
		t.Fatalf("someone else's payment must not be visible: %v", err)
	}
	if _, err := r.svc.Status(r.ctx, acct, "nope"); !errors.Is(err, ErrNotFound) {
		t.Fatalf("%v", err)
	}
}

func TestAFullPurchaseCreditsTheWalletExactlyOnce(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)

	// The invoice carries the server's price, the payment's id as payload and the pay token.
	if r.bale.invoiceCount() != 1 {
		t.Fatalf("invoices: %d", r.bale.invoiceCount())
	}
	inv := r.bale.invoices[0]
	if inv.ChatID != buyer || inv.Payload != p.ID || inv.ProviderToken != "WALLET-pay-secret-token" ||
		len(inv.Prices) != 1 || inv.Prices[0].Amount != 5_000_000 {
		t.Fatalf("invoice: %+v", inv)
	}
	if n := len([]rune(inv.Title)); n < 1 || n > 32 {
		t.Fatalf("Bale titles are 1-32 characters, got %d", n)
	}
	if n := len([]rune(inv.Description)); n < 1 || n > 255 {
		t.Fatalf("Bale descriptions are 1-255 characters, got %d", n)
	}

	if a := r.preCheckout(buyer, p.ID, 5_000_000); !a.OK {
		t.Fatalf("a good payment was refused: %+v", a)
	}
	if err := r.paid(buyer, p.ID, 5_000_000, "ch1"); err != nil {
		t.Fatal(err)
	}
	got, _, _ := r.st.Payment(r.ctx, p.ID)
	if got.Status != store.PaymentCredited || got.ChargeID != "ch1" || got.ProviderChargeID != "p-ch1" || got.CreditedAt.IsZero() {
		t.Fatalf("%+v", got)
	}
	if w := r.cards.wallet(acct); w != 5_000_000 {
		t.Fatalf("the wallet holds %d units, want 5,000,000 (500 credits)", w)
	}
	if !strings.Contains(r.bale.lastText(), "500") {
		t.Fatalf("the buyer should be told: %q", r.bale.lastText())
	}

	// The same confirmation arriving again changes nothing.
	for i := 0; i < 3; i++ {
		if err := r.paid(buyer, p.ID, 5_000_000, "ch1"); err != nil {
			t.Fatal(err)
		}
	}
	if w := r.cards.wallet(acct); w != 5_000_000 {
		t.Fatalf("a redelivered confirmation credited again: %d", w)
	}
}

func TestPreCheckoutRefusesAnythingThisServerDidNotOffer(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	for name, c := range map[string]struct {
		user    int64
		payload string
		amount  int64
	}{
		"an invoice nobody made": {buyer, "deadbeef", 5_000_000},
		"another Bale account":   {buyer + 1, p.ID, 5_000_000},
		"a lowered amount":       {buyer, p.ID, 50_000},
		"an empty payload":       {buyer, "", 5_000_000},
	} {
		if a := r.preCheckout(c.user, c.payload, c.amount); a.OK || a.Why == "" {
			t.Errorf("%s was accepted: %+v", name, a)
		}
	}
	// Past its time.
	r.clk.add(31 * time.Minute)
	if a := r.preCheckout(buyer, p.ID, 5_000_000); a.OK {
		t.Fatalf("an expired invoice must not take money: %+v", a)
	}
}

func TestAWrongCurrencyOrAnAlreadyPaidInvoiceIsRefused(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	r.svc.HandleUpdate(r.ctx, Update{PreCheckoutQuery: &PreCheckoutQuery{ID: "q", From: User{ID: buyer}, Currency: "USD", TotalAmount: 5_000_000, InvoicePayload: p.ID}}) //nolint:errcheck
	if a := r.bale.lastAnswer(t); a.OK {
		t.Fatal("a payment in another currency was accepted")
	}
	if err := r.paid(buyer, p.ID, 5_000_000, "ch1"); err != nil {
		t.Fatal(err)
	}
	if a := r.preCheckout(buyer, p.ID, 5_000_000); a.OK {
		t.Fatal("an invoice that is paid cannot be paid again")
	}
}

func TestMoneyForTheWrongAmountOrAnUnknownInvoiceCreditsNothing(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	if err := r.paid(buyer, p.ID, 50_000, "cheap"); err != nil {
		t.Fatal(err)
	}
	if err := r.paid(buyer, "no-such-invoice", 5_000_000, "ghost"); err != nil {
		t.Fatal(err)
	}
	got, _, _ := r.st.Payment(r.ctx, p.ID)
	if got.Status == store.PaymentPaid || got.Status == store.PaymentCredited || r.cards.wallet(acct) != 0 {
		t.Fatalf("a wrong amount must credit nothing: %+v wallet=%d", got, r.cards.wallet(acct))
	}
	if !strings.Contains(got.LastError, "cheap") {
		t.Fatalf("the charge id should be kept for the operator: %q", got.LastError)
	}
	// The right amount still works afterwards.
	if err := r.paid(buyer, p.ID, 5_000_000, "good"); err != nil {
		t.Fatal(err)
	}
	if r.cards.wallet(acct) != 5_000_000 {
		t.Fatal("the proper payment was not credited")
	}
}

func TestPayingTheSameInvoiceTwiceCreditsOnceAndFlagsTheSecond(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	if err := r.paid(buyer, p.ID, 5_000_000, "first"); err != nil {
		t.Fatal(err)
	}
	if err := r.paid(buyer, p.ID, 5_000_000, "second"); err != nil {
		t.Fatal(err)
	}
	if w := r.cards.wallet(acct); w != 5_000_000 {
		t.Fatalf("a double payment credited %d units", w)
	}
	got, _, _ := r.st.Payment(r.ctx, p.ID)
	if !strings.Contains(got.LastError, "second") {
		t.Fatalf("the refund to do should be on the record: %q", got.LastError)
	}
}

func TestALatePaymentOnAnExpiredPaymentIsStillHonoured(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	r.clk.add(time.Hour)
	r.svc.Reconcile(r.ctx)
	if got, _, _ := r.st.Payment(r.ctx, p.ID); got.Status != store.PaymentExpired {
		t.Fatalf("unpaid and out of time: %s", got.Status)
	}
	// Money that moved is never ignored.
	if err := r.paid(buyer, p.ID, 5_000_000, "late"); err != nil {
		t.Fatal(err)
	}
	if r.cards.wallet(acct) != 5_000_000 {
		t.Fatal("a payment that Bale confirmed was dropped because it came late")
	}
}

func TestPaidButTheCardsAreEmptyIsCreditedOnceANewCardIsAdded(t *testing.T) {
	r := newRig(t, map[string]int64{"GC-AAAA": 0, "GC-BBBB": 0})
	p := r.invoiced(t, buyer)
	if err := r.paid(buyer, p.ID, 5_000_000, "ch"); err != nil {
		t.Fatal(err)
	}
	got, _, _ := r.st.Payment(r.ctx, p.ID)
	if got.Status != store.PaymentPaid || got.LastError == "" {
		t.Fatalf("paid but not credited must stay paid with the reason: %+v", got)
	}
	if !strings.Contains(r.bale.lastText(), "ثبت شد") {
		t.Fatalf("the buyer should hear the payment was recorded: %q", r.bale.lastText())
	}
	// A gift card only ever shrinks, so the admin issues a new one and the operator adds its code and restarts.
	r.cards.mu.Lock()
	r.cards.stock["GC-NEW"] = 100_000_000
	r.cards.mu.Unlock()
	cfg := testConfig()
	cfg.GiftCards = []string{"GC-AAAA", "GC-BBBB", "GC-NEW"}
	restarted := New(cfg, Deps{Store: r.led, Bale: r.bale, Cards: r.cards, Log: quiet(), Now: r.clk.now})
	restarted.Reconcile(r.ctx)
	got, _, _ = r.st.Payment(r.ctx, p.ID)
	if got.Status != store.PaymentCredited || r.cards.wallet(acct) != 5_000_000 {
		t.Fatalf("not credited after the new card: %+v wallet=%d", got, r.cards.wallet(acct))
	}
}

func TestAPurchaseThatNoSingleCardCanCoverIsSplit(t *testing.T) {
	r := newRig(t, map[string]int64{"GC-AAAA": 2_000_000, "GC-BBBB": 100_000_000})
	p := r.invoiced(t, buyer)
	if err := r.paid(buyer, p.ID, 5_000_000, "ch"); err != nil {
		t.Fatal(err)
	}
	got, _, _ := r.st.Payment(r.ctx, p.ID)
	if got.Status != store.PaymentCredited || r.cards.wallet(acct) != 5_000_000 {
		t.Fatalf("%+v wallet=%d", got, r.cards.wallet(acct))
	}
	var done int64
	for _, part := range got.Settlement {
		if part.State == "done" {
			done += part.Units
		}
	}
	if done != 5_000_000 || len(got.Settlement) < 2 {
		t.Fatalf("expected a split settlement: %+v", got.Settlement)
	}
	for _, part := range got.Settlement {
		if !strings.HasPrefix(part.Ref, "bale:"+p.ID+":") || len([]rune(part.Ref)) > 80 {
			t.Fatalf("a gift card ref must be stable and at most 80 characters: %q", part.Ref)
		}
	}
}

func TestADecillionOutageAfterPaymentNeverLosesOrDoublesCredit(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	r.cards.down = 2
	if err := r.paid(buyer, p.ID, 5_000_000, "ch"); err != nil {
		t.Fatalf("an outage is not a failure of the update: %v", err)
	}
	if got, _, _ := r.st.Payment(r.ctx, p.ID); got.Status != store.PaymentPaid {
		t.Fatalf("the payment is real: %s", got.Status)
	}
	for i := 0; i < 4; i++ {
		r.svc.Reconcile(r.ctx)
	}
	if got, _, _ := r.st.Payment(r.ctx, p.ID); got.Status != store.PaymentCredited {
		t.Fatalf("not credited after Decillion came back: %s", got.Status)
	}
	if w := r.cards.wallet(acct); w != 5_000_000 {
		t.Fatalf("credited %d units", w)
	}
}

func TestACrashBetweenTheChargeAndTheRecordCannotCreditTwice(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	// Saves: "paid" (1), the settlement plan (2) succeed; the charge then goes through at Decillion,
	// but nothing after it can be recorded: the process effectively dies right there.
	r.led.okFirst, r.led.fails = 2, 100
	_ = r.paid(buyer, p.ID, 5_000_000, "ch")
	if w := r.cards.wallet(acct); w != 5_000_000 {
		t.Fatalf("the charge should have gone through before the crash: %d", w)
	}
	got, _, _ := r.st.Payment(r.ctx, p.ID)
	if got.Status != store.PaymentPaid || len(got.Settlement) != 1 || got.Settlement[0].State != "planned" {
		t.Fatalf("the record should still say the charge is only planned: %+v", got)
	}
	// After the restart the plan is found and its charge repeated with the same ref.
	r.led.fails = 0
	r.svc.Reconcile(r.ctx)
	got, _, _ = r.st.Payment(r.ctx, p.ID)
	if got.Status != store.PaymentCredited {
		t.Fatalf("not finished after restart: %+v", got)
	}
	if w := r.cards.wallet(acct); w != 5_000_000 {
		t.Fatalf("the repeated charge credited twice: %d", w)
	}
	if len(got.Settlement) != 1 {
		t.Fatalf("the plan must be reused, not remade: %+v", got.Settlement)
	}
}

func TestRedeliveredStartDoesNotSendASecondInvoice(t *testing.T) {
	r := newRig(t, nil)
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	code := co.StartURL[len(co.StartURL)-8:]
	r.say(t, buyer, 10, "/start "+code)
	r.say(t, buyer, 10, "/start "+code) // the same message, delivered again after a restart
	if n := r.bale.invoiceCount(); n != 1 {
		t.Fatalf("%d invoices for one message", n)
	}
	r.say(t, buyer, 11, "/start "+code) // a newer message: the buyer asked again
	if n := r.bale.invoiceCount(); n != 2 {
		t.Fatalf("a new request should get a new invoice, have %d", n)
	}
}

func TestTheCodeIsReadHowPeopleTypeIt(t *testing.T) {
	r := newRig(t, nil)
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	typed := strings.ToLower(co.Code) // "xxxx-xxxx", pasted as plain text with no /start
	r.say(t, buyer, 10, " "+typed+" ")
	if r.bale.invoiceCount() != 1 {
		t.Fatalf("the code as plain text should work: %q", r.bale.lastText())
	}
	for _, c := range []struct {
		in   string
		want bool
	}{
		{"", false}, {"abc", false}, {"ABCD-EFGH", true}, {"abcd efgh", true}, {"۲۳۴۵۶۷۸۹", true}, {"٢٣٤٥٦٧٨٩", true},
		{"0123-4567", false}, {"AB CD 23 45", true}, {"ABCDEFGHJ", false}, {"ABCDEFGé", false},
	} {
		if _, ok := normalizeCode(c.in); ok != c.want {
			t.Errorf("normalizeCode(%q) = %v, want %v", c.in, ok, c.want)
		}
	}
}

func TestGuessingCodesIsLimited(t *testing.T) {
	r := newRig(t, nil)
	for i := 0; i < maxCodeFailures; i++ {
		r.say(t, buyer, int64(100+i), "/start ABCDEFGH")
	}
	if !strings.Contains(r.bale.lastText(), "معتبر نیست") {
		t.Fatalf("a wrong code is answered: %q", r.bale.lastText())
	}
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	r.say(t, buyer, 200, "/start "+co.StartURL[len(co.StartURL)-8:])
	if r.bale.invoiceCount() != 0 {
		t.Fatal("after too many wrong codes even a right one waits")
	}
	if !strings.Contains(r.bale.lastText(), "تعداد تلاش") {
		t.Fatalf("%q", r.bale.lastText())
	}
	r.clk.add(11 * time.Minute)
	r.say(t, buyer, 201, "/start "+co.StartURL[len(co.StartURL)-8:])
	if r.bale.invoiceCount() != 1 {
		t.Fatal("the pause should end")
	}
}

func TestAnExpiredOrPaidCodeIsNotInvoiced(t *testing.T) {
	r := newRig(t, nil)
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	r.clk.add(31 * time.Minute)
	r.say(t, buyer, 10, "/start "+co.StartURL[len(co.StartURL)-8:])
	if r.bale.invoiceCount() != 0 {
		t.Fatal("an expired code must not get an invoice")
	}
	r2 := newRig(t, nil)
	p := r2.invoiced(t, buyer)
	if err := r2.paid(buyer, p.ID, 5_000_000, "ch"); err != nil {
		t.Fatal(err)
	}
	r2.say(t, buyer, 50, "/start "+p.Code)
	if r2.bale.invoiceCount() != 1 || !strings.Contains(r2.bale.lastText(), "قبلاً") {
		t.Fatalf("a paid purchase is not invoiced again: %q", r2.bale.lastText())
	}
}

func TestOnlyPrivateChatsAndRealPeopleAreServed(t *testing.T) {
	r := newRig(t, nil)
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	code := co.StartURL[len(co.StartURL)-8:]
	r.svc.HandleUpdate(r.ctx, Update{Message: &Message{MessageID: 1, From: &User{ID: buyer}, Chat: Chat{ID: -5, Type: "group"}, Text: "/start " + code}})           //nolint:errcheck
	r.svc.HandleUpdate(r.ctx, Update{Message: &Message{MessageID: 2, From: &User{ID: 9, IsBot: true}, Chat: Chat{ID: 9, Type: "private"}, Text: "/start " + code}}) //nolint:errcheck
	r.svc.HandleUpdate(r.ctx, Update{Message: &Message{MessageID: 3, Chat: Chat{ID: 9, Type: "private"}, Text: "/start " + code}})                                  //nolint:errcheck
	if r.bale.invoiceCount() != 0 {
		t.Fatal("a group, a bot and a message without a sender must not get invoices")
	}
}

func TestBareStartAndOtherCommandsGetHelp(t *testing.T) {
	r := newRig(t, nil)
	r.say(t, buyer, 1, "/start")
	if !strings.Contains(r.bale.lastText(), "سلام") {
		t.Fatalf("%q", r.bale.lastText())
	}
	r.say(t, buyer, 2, "/help@aseman_pay_bot")
	if !strings.Contains(r.bale.lastText(), "کد") {
		t.Fatalf("%q", r.bale.lastText())
	}
}

func TestAFailedInvoiceCanBeAskedForAgain(t *testing.T) {
	r := newRig(t, nil)
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	code := co.StartURL[len(co.StartURL)-8:]
	r.bale.invErr = errors.New("bale is down")
	r.say(t, buyer, 10, "/start "+code)
	if got, _, _ := r.st.Payment(r.ctx, co.Payment.ID); got.Status != store.PaymentPending {
		t.Fatalf("no invoice went out, so it is still pending: %s", got.Status)
	}
	r.bale.invErr = nil
	r.say(t, buyer, 11, "/start "+code)
	if r.bale.invoiceCount() != 1 {
		t.Fatal("the retry should get an invoice")
	}
}

func TestAConfirmationThatCannotBeSavedIsRetriedNotLost(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	r.led.fails = 1
	if err := r.paid(buyer, p.ID, 5_000_000, "ch"); err == nil {
		t.Fatal("an unsaved confirmation must be reported so the update stays unconfirmed")
	}
	if err := r.paid(buyer, p.ID, 5_000_000, "ch"); err != nil {
		t.Fatal(err)
	}
	if r.cards.wallet(acct) != 5_000_000 {
		t.Fatal("not credited after the retry")
	}
}

func TestSimultaneousConfirmationsCreditOnce(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	var wg sync.WaitGroup
	for i := 0; i < 8; i++ {
		wg.Add(1)
		go func() { defer wg.Done(); _ = r.paid(buyer, p.ID, 5_000_000, "ch") }()
	}
	wg.Wait()
	if w := r.cards.wallet(acct); w != 5_000_000 {
		t.Fatalf("credited %d units", w)
	}
}

// ---- the run loop ----------------------------------------------------------

func TestRunLearnsTheBotThenServesUpdatesInOrderAndConfirmsThem(t *testing.T) {
	r := newRig(t, nil)
	r.svc.setBot("")
	co, _ := func() (*Checkout, error) {
		r.svc.setBot("aseman_pay_bot")
		c, e := r.svc.Checkout(r.ctx, acct, "c500")
		r.svc.setBot("")
		return c, e
	}()
	code := co.StartURL[len(co.StartURL)-8:]
	r.bale.queue = []Update{
		{UpdateID: 5, Message: &Message{MessageID: 1, From: &User{ID: buyer}, Chat: Chat{ID: buyer, Type: "private"}, Text: "/start " + code}},
	}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() { r.svc.Run(ctx); close(done) }()
	waitFor(t, func() bool { return r.bale.invoiceCount() == 1 })
	p, _, _ := r.st.Payment(ctx, co.Payment.ID)
	// The buyer pays: the confirmation arrives through the same poll.
	r.bale.mu.Lock()
	r.bale.queue = append(r.bale.queue, Update{UpdateID: 6, Message: &Message{From: &User{ID: buyer}, Chat: Chat{ID: buyer, Type: "private"},
		SuccessfulPayment: &SuccessfulPayment{Currency: "IRR", TotalAmount: 5_000_000, InvoicePayload: p.ID, ChargeID: "c"}}})
	r.bale.mu.Unlock()
	waitFor(t, func() bool { return r.cards.wallet(acct) == 5_000_000 })
	cancel()
	<-done
	if r.svc.botName() != "aseman_pay_bot" {
		t.Fatal("the bot's name was not learned")
	}
	r.bale.mu.Lock()
	defer r.bale.mu.Unlock()
	if r.bale.invoices[0].Payload != p.ID || len(r.bale.invoices) != 1 {
		t.Fatalf("an update was handled more than once: %+v", r.bale.invoices)
	}
	var sawNext bool
	for _, o := range r.bale.offsets {
		if o == 7 {
			sawNext = true
		}
		if o > 7 {
			t.Fatalf("offset %d is past the last update", o)
		}
	}
	if !sawNext {
		t.Fatalf("updates were never confirmed: %v", r.bale.offsets)
	}
}

func TestAPaymentConfirmationIsNeverGivenUpOn(t *testing.T) {
	r := newRig(t, nil)
	p := r.invoiced(t, buyer)
	r.led.fails = 7 // far more than the five tries any other update gets
	up := Update{UpdateID: 9, Message: &Message{From: &User{ID: buyer}, Chat: Chat{ID: buyer, Type: "private"},
		SuccessfulPayment: &SuccessfulPayment{Currency: "IRR", TotalAmount: 5_000_000, InvoicePayload: p.ID, ChargeID: "c"}}}
	r.svc.process(r.ctx, up)
	if r.cards.wallet(acct) != 5_000_000 {
		t.Fatal("a confirmation was dropped while the database was failing")
	}
}

func TestAnOrdinaryUpdateThatKeepsFailingIsDroppedSoTheQueueMoves(t *testing.T) {
	r := newRig(t, nil)
	co, _ := r.svc.Checkout(r.ctx, acct, "c500")
	r.led.fails = 1000
	up := Update{UpdateID: 1, Message: &Message{MessageID: 1, From: &User{ID: buyer}, Chat: Chat{ID: buyer, Type: "private"}, Text: "/start " + co.StartURL[len(co.StartURL)-8:]}}
	done := make(chan struct{})
	go func() { r.svc.process(r.ctx, up); close(done) }()
	select {
	case <-done:
	case <-time.After(5 * time.Second):
		t.Fatal("a poison update blocks the queue forever")
	}
}

func TestRunKeepsTryingWhenBaleIsUnreachable(t *testing.T) {
	r := newRig(t, nil)
	r.svc.setBot("")
	r.bale.meErr = errors.New("no route to bale")
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() { r.svc.Run(ctx); close(done) }()
	time.Sleep(20 * time.Millisecond)
	if r.svc.botName() != "" {
		t.Fatal("no name yet")
	}
	r.bale.mu.Lock()
	r.bale.meErr = nil
	r.bale.mu.Unlock()
	waitFor(t, func() bool { return r.svc.botName() == "aseman_pay_bot" })
	cancel()
	<-done
}

func waitFor(t *testing.T, cond func() bool) {
	t.Helper()
	deadline := time.Now().Add(5 * time.Second)
	for !cond() {
		if time.Now().After(deadline) {
			t.Fatal("timed out")
		}
		time.Sleep(2 * time.Millisecond)
	}
}
