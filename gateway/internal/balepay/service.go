package balepay

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"log/slog"
	"strings"
	"sync"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/store"
)

// Ledger keeps the payments. *store.Store is the real one.
type Ledger interface {
	SavePayment(ctx context.Context, p store.Payment) error
	Payment(ctx context.Context, id string) (store.Payment, bool, error)
	PaymentByCode(ctx context.Context, code string) (store.Payment, bool, error)
	OpenPayments(ctx context.Context) ([]store.Payment, error)
}

// Errors the API maps to statuses.
var (
	ErrUnknownPack = errors.New("that credit pack does not exist")
	ErrNotFound    = errors.New("no such payment")
	// ErrNotReady: the bot's identity is not known yet (Bale has not answered), so no link can be made.
	ErrNotReady = errors.New("the payment service is starting")
)

// baleLinkBase is where Bale's bot links live: https://ble.ir/<bot username>.
const baleLinkBase = "https://ble.ir/"

// Deps is what a Service needs. Bale and Cards default to the real clients.
type Deps struct {
	Store        Ledger
	Bale         BotAPI
	Cards        Cards
	DecillionURL string
	Log          *slog.Logger
	Now          func() time.Time
}

// Service sells credits through a Bale bot.
type Service struct {
	cfg   *Config
	packs []Pack
	st    Ledger
	bale  BotAPI
	cards *pool
	log   *slog.Logger
	now   func() time.Time

	locks keyedLock
	fails failureLimiter
	// sleep waits d or until ctx ends; replaceable in tests.
	sleep func(ctx context.Context, d time.Duration)

	mu  sync.Mutex
	bot string // the bot's username, once Bale has said
}

// New makes the service. Nothing happens until Run.
func New(cfg *Config, d Deps) *Service {
	if d.Log == nil {
		d.Log = slog.Default()
	}
	if d.Now == nil {
		d.Now = time.Now
	}
	if d.Bale == nil {
		d.Bale = NewClient(cfg.APIURL, cfg.BotToken)
	}
	if d.Cards == nil {
		d.Cards = &Decillion{BaseURL: d.DecillionURL, Key: cfg.DecillionKey}
	}
	return &Service{
		cfg:   cfg,
		packs: BuildPacks(cfg.TomanPerCredit, cfg.PackCredits),
		st:    d.Store,
		bale:  d.Bale,
		cards: newPool(cfg.GiftCards, d.Cards, d.Log),
		log:   d.Log,
		now:   d.Now,
		sleep: sleepCtx,
	}
}

func sleepCtx(ctx context.Context, d time.Duration) {
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-ctx.Done():
	case <-t.C:
	}
}

// ---- what the app sees -----------------------------------------------------

// PackView is a pack as the app lists it.
type PackView struct {
	ID         string `json:"id"`
	Credits    int64  `json:"credits"`
	PriceToman int64  `json:"price_toman"`
}

// Info is what the app needs to draw a "pay with Bale" screen.
type Info struct {
	Enabled  bool       `json:"enabled"`
	Currency string     `json:"currency"`
	Bot      string     `json:"bot,omitempty"`
	Packs    []PackView `json:"packs"`
}

// Info lists the packs on sale.
func (s *Service) Info() Info {
	in := Info{Enabled: true, Currency: "IRT", Bot: s.botName(), Packs: []PackView{}}
	for _, p := range s.packs {
		in.Packs = append(in.Packs, PackView{ID: p.ID, Credits: p.Credits, PriceToman: p.PriceToman})
	}
	return in
}

// View is a payment as its buyer sees it. Nothing about the Bale account or the card is in it.
type View struct {
	ID         string    `json:"id"`
	Status     string    `json:"status"`
	Credits    int64     `json:"credits"`
	PriceToman int64     `json:"price_toman"`
	CreatedAt  time.Time `json:"created_at"`
	ExpiresAt  time.Time `json:"expires_at"`
	CreditedAt time.Time `json:"credited_at,omitzero"`
}

func (s *Service) view(p store.Payment) View {
	status := p.Status
	// An unpaid payment past its time reads as expired even before the background pass closes it.
	if (status == store.PaymentPending || status == store.PaymentInvoiced) && !s.now().Before(p.ExpiresAt) {
		status = store.PaymentExpired
	}
	return View{ID: p.ID, Status: string(status), Credits: p.Credits, PriceToman: p.PriceToman,
		CreatedAt: p.CreatedAt, ExpiresAt: p.ExpiresAt, CreditedAt: p.CreditedAt}
}

// Checkout is a purchase the buyer must now continue in the bot.
type Checkout struct {
	Payment View `json:"payment"`
	// Code is what the buyer sends the bot if the link does not carry it over (XXXX-XXXX).
	Code string `json:"code"`
	Bot  string `json:"bot"`
	// BotURL opens the bot; StartURL opens it with the code already attached.
	BotURL   string `json:"bot_url"`
	StartURL string `json:"start_url"`
}

// Checkout starts a purchase of a pack for account. The price comes from the
// server's own packs. Asking again for the same pack while one is still open
// returns that one, so repeated taps do not pile up payments.
func (s *Service) Checkout(ctx context.Context, account, packID string) (*Checkout, error) {
	pack, ok := findPack(s.packs, packID)
	if !ok {
		return nil, ErrUnknownPack
	}
	bot := s.botName()
	if bot == "" {
		return nil, ErrNotReady
	}
	open, err := s.st.OpenPayments(ctx)
	if err != nil {
		return nil, err
	}
	now := s.now()
	for _, p := range open {
		if p.Account == account && p.PackID == pack.ID && (p.Status == store.PaymentPending || p.Status == store.PaymentInvoiced) && now.Before(p.ExpiresAt) {
			return s.checkout(p, bot), nil
		}
	}
	p := store.Payment{
		ID: randomHex(16), Account: account, PackID: pack.ID, Credits: pack.Credits, Units: pack.Units,
		PriceToman: pack.PriceToman, PriceRial: pack.PriceRial, Status: store.PaymentPending,
		Settlement: []store.SettlementPart{}, CreatedAt: now.UTC(), UpdatedAt: now.UTC(), ExpiresAt: now.Add(s.cfg.TTL).UTC(),
	}
	for try := 0; ; try++ {
		p.Code = newCode()
		err := s.st.SavePayment(ctx, p)
		if err == nil {
			break
		}
		if !errors.Is(err, store.ErrPaymentCodeTaken) || try >= 4 {
			return nil, err
		}
	}
	s.log.Info("bale payment opened", "payment", p.ID, "pack", p.PackID, "account", p.Account)
	return s.checkout(p, bot), nil
}

func (s *Service) checkout(p store.Payment, bot string) *Checkout {
	return &Checkout{
		Payment: s.view(p), Code: p.Code[:4] + "-" + p.Code[4:], Bot: bot,
		BotURL: baleLinkBase + bot, StartURL: baleLinkBase + bot + "?start=" + p.Code,
	}
}

// Status is one of account's payments, for the app to poll. A payment that is
// not theirs is "no such payment".
func (s *Service) Status(ctx context.Context, account, id string) (*View, error) {
	p, ok, err := s.st.Payment(ctx, id)
	if err != nil {
		return nil, err
	}
	if !ok || p.Account != account {
		return nil, ErrNotFound
	}
	v := s.view(p)
	return &v, nil
}

func (s *Service) botName() string {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.bot
}

func (s *Service) setBot(name string) {
	s.mu.Lock()
	s.bot = name
	s.mu.Unlock()
}

// ---- the bot ---------------------------------------------------------------

// What the bot says. Persian first: it is what Bale's people read.
const (
	msgWelcome = "سلام! 👋\nبرای خرید اعتبار آسمان، از داخل برنامهٔ آسمان گزینهٔ «خرید اعتبار با بله» را بزنید تا به همین‌جا بیایید. اگر برنامه کدی نشان داد، همان کد را برای من بفرستید."
	msgHelp    = "برای خرید اعتبار، از برنامهٔ آسمان درخواست خرید بدهید و کدی که نشان می‌دهد را اینجا بفرستید."
	msgBadCode = "این کد معتبر نیست یا منقضی شده است. از برنامهٔ آسمان دوباره درخواست خرید بدهید."
	msgTooMany = "تعداد تلاش‌ها زیاد بود؛ چند دقیقه دیگر دوباره امتحان کنید."
	msgPaidAlr = "این خرید قبلاً پرداخت شده است."
	msgInvFail = "ارسال صورت‌حساب انجام نشد. چند لحظه دیگر کد را دوباره بفرستید."
	msgPaidBut = "پرداخت شما ثبت شد؛ افزودن اعتبار به حساب آسمان تا چند دقیقهٔ دیگر انجام می‌شود."
	// answers to the pre-checkout question, shown to the buyer by Bale
	msgPreBad     = "این صورت‌حساب معتبر نیست. از برنامهٔ آسمان دوباره شروع کنید."
	msgPreExpired = "این صورت‌حساب منقضی شده است. از برنامهٔ آسمان دوباره شروع کنید."
	msgPreOther   = "این صورت‌حساب برای حساب بلهٔ دیگری صادر شده است."
	msgPreTemp    = "خطای موقتی رخ داد؛ چند لحظه دیگر دوباره تلاش کنید."
)

func creditedText(credits int64) string {
	return fmt.Sprintf("✅ پرداخت شما انجام شد و %d اعتبار به حساب آسمان شما اضافه شد.", credits)
}

// HandleUpdate does what one update from Bale asks. It returns an error only
// for a failure that trying again may fix (the database, a payment that could
// not be saved); anything the buyer did wrong is answered in the chat instead.
func (s *Service) HandleUpdate(ctx context.Context, u Update) error {
	switch {
	case u.PreCheckoutQuery != nil:
		s.preCheckout(ctx, u.PreCheckoutQuery)
		return nil
	case u.Message != nil && u.Message.SuccessfulPayment != nil:
		return s.onPaid(ctx, u.Message)
	case u.Message != nil && u.Message.Text != "":
		return s.onText(ctx, u.Message)
	}
	return nil
}

func (s *Service) reply(ctx context.Context, chat int64, text string) {
	if err := s.bale.SendMessage(ctx, chat, text); err != nil && ctx.Err() == nil {
		s.log.Warn("the bale bot could not reply", "error", err)
	}
}

func (s *Service) onText(ctx context.Context, m *Message) error {
	if m.From == nil || m.From.IsBot || (m.Chat.Type != "" && m.Chat.Type != "private") {
		return nil
	}
	text := strings.TrimSpace(m.Text)
	arg := text
	if strings.HasPrefix(text, "/") {
		cmd, rest, _ := strings.Cut(text, " ")
		if i := strings.IndexByte(cmd, '@'); i >= 0 {
			cmd = cmd[:i]
		}
		if !strings.EqualFold(cmd, "/start") {
			s.reply(ctx, m.Chat.ID, msgHelp)
			return nil
		}
		if arg = strings.TrimSpace(rest); arg == "" {
			s.reply(ctx, m.Chat.ID, msgWelcome)
			return nil
		}
	}
	code, ok := normalizeCode(arg)
	if !ok {
		s.reply(ctx, m.Chat.ID, msgHelp)
		return nil
	}
	return s.claim(ctx, m, code)
}

// claim binds the payment a code belongs to onto the buyer who presented it, and invoices them.
func (s *Service) claim(ctx context.Context, m *Message, code string) error {
	if s.fails.blocked(m.From.ID, s.now()) {
		s.reply(ctx, m.Chat.ID, msgTooMany)
		return nil
	}
	p, ok, err := s.st.PaymentByCode(ctx, code)
	if err != nil {
		return err
	}
	if !ok {
		s.fails.record(m.From.ID, s.now())
		s.reply(ctx, m.Chat.ID, msgBadCode)
		return nil
	}
	defer s.locks.lock(p.ID)()
	if p, ok, err = s.st.Payment(ctx, p.ID); err != nil || !ok {
		return err
	}
	switch p.Status {
	case store.PaymentPaid, store.PaymentCredited:
		s.reply(ctx, m.Chat.ID, msgPaidAlr)
		return nil
	case store.PaymentExpired:
		s.reply(ctx, m.Chat.ID, msgBadCode)
		return nil
	}
	if !s.now().Before(p.ExpiresAt) {
		s.setStatus(ctx, &p, store.PaymentExpired)
		s.reply(ctx, m.Chat.ID, msgBadCode)
		return nil
	}
	// The same message delivered again (after a restart) must not send a second invoice.
	if p.Status == store.PaymentInvoiced && p.BaleChatID == m.Chat.ID && m.MessageID != 0 && p.BindMessageID >= m.MessageID {
		return nil
	}
	p.BaleUserID, p.BaleChatID, p.BindMessageID = m.From.ID, m.Chat.ID, m.MessageID
	if err := s.save(ctx, &p); err != nil {
		return err
	}
	sent, err := s.bale.SendInvoice(ctx, Invoice{
		ChatID:        m.Chat.ID,
		Title:         "اعتبار آسمان",
		Description:   fmt.Sprintf("خرید %d اعتبار برای حساب آسمان شما", p.Credits),
		Payload:       p.ID,
		ProviderToken: s.cfg.PayToken,
		Prices:        []LabeledPrice{{Label: fmt.Sprintf("%d اعتبار", p.Credits), Amount: p.PriceRial}},
	})
	if err != nil {
		if ctx.Err() != nil {
			return nil
		}
		s.log.Error("the bale invoice could not be sent", "payment", p.ID, "error", err)
		s.reply(ctx, m.Chat.ID, msgInvFail)
		return nil
	}
	p.Status, p.InvoiceMessageID, p.ExpiresAt = store.PaymentInvoiced, sent.MessageID, s.now().Add(s.cfg.TTL).UTC()
	if err := s.save(ctx, &p); err != nil {
		s.log.Error("an invoice was sent but could not be recorded", "payment", p.ID, "error", err)
		return err
	}
	s.log.Info("bale invoice sent", "payment", p.ID)
	return nil
}

// preCheckout answers Bale's last question before it takes the buyer's money.
// Bale only moves money for an invoice this server made, at the price it set.
func (s *Service) preCheckout(ctx context.Context, q *PreCheckoutQuery) {
	reason := s.checkPreCheckout(ctx, q)
	if reason == "" {
		s.answer(ctx, q.ID, true, "")
		return
	}
	s.log.Warn("a bale payment was refused before checkout", "payload", q.InvoicePayload, "reason", reason)
	s.answer(ctx, q.ID, false, reasonText(reason))
}

func (s *Service) answer(ctx context.Context, id string, ok bool, why string) {
	if err := s.bale.AnswerPreCheckoutQuery(ctx, id, ok, why); err != nil && ctx.Err() == nil {
		// Bale wants the answer within seconds; trying again later would be too late.
		s.log.Error("the bale pre-checkout answer failed", "error", err)
	}
}

func reasonText(reason string) string {
	switch reason {
	case "expired":
		return msgPreExpired
	case "other":
		return msgPreOther
	case "temporary":
		return msgPreTemp
	}
	return msgPreBad
}

// checkPreCheckout returns "" when the payment may go ahead, else why not.
func (s *Service) checkPreCheckout(ctx context.Context, q *PreCheckoutQuery) string {
	if q.InvoicePayload == "" {
		return "unknown invoice"
	}
	defer s.locks.lock(q.InvoicePayload)()
	p, ok, err := s.st.Payment(ctx, q.InvoicePayload)
	switch {
	case err != nil:
		s.log.Error("the pre-checkout lookup failed", "error", err)
		return "temporary"
	case !ok:
		return "unknown invoice"
	case p.Status != store.PaymentPending && p.Status != store.PaymentInvoiced:
		if p.Status == store.PaymentExpired {
			return "expired"
		}
		return "already paid"
	case !s.now().Before(p.ExpiresAt):
		return "expired"
	case p.BaleUserID == 0 || q.From.ID != p.BaleUserID:
		return "other"
	case q.TotalAmount != p.PriceRial:
		return "amount differs"
	case !currencyOK(q.Currency):
		return "currency differs"
	}
	return ""
}

// currencyOK: invoices are made in Rial. Bale may leave the field out or spell it in any case.
func currencyOK(c string) bool { return c == "" || strings.EqualFold(c, "IRR") }

// onPaid handles Bale's confirmation that the buyer paid. An update from Bale's
// own channel is the proof: it arrived over a connection this server opened with
// the bot's token, and a buyer cannot make Bale produce one.
func (s *Service) onPaid(ctx context.Context, m *Message) error {
	sp := m.SuccessfulPayment
	defer s.locks.lock(sp.InvoicePayload)()
	p, ok, err := s.st.Payment(ctx, sp.InvoicePayload)
	if err != nil {
		return err
	}
	if !ok {
		s.log.Error("MONEY TAKEN FOR AN INVOICE THIS SERVER DOES NOT KNOW: look it up in the Bale panel",
			"payload", sp.InvoicePayload, "amount_rial", sp.TotalAmount, "charge_id", sp.ChargeID, "provider_charge_id", sp.ProviderChargeID)
		return nil
	}
	if p.Status == store.PaymentPaid || p.Status == store.PaymentCredited {
		if p.ChargeID != sp.ChargeID {
			s.log.Error("DOUBLE PAYMENT: the same invoice was paid twice, one needs a refund in the Bale panel",
				"payment", p.ID, "first_charge", p.ChargeID, "second_charge", sp.ChargeID)
			p.LastError = "paid twice: refund charge " + sp.ChargeID
			_ = s.save(ctx, &p)
			return nil
		}
		return s.credit(ctx, &p) // a redelivered update: finish crediting if it is not done
	}
	if sp.TotalAmount != p.PriceRial || !currencyOK(sp.Currency) {
		s.log.Error("MONEY TAKEN FOR A DIFFERENT AMOUNT: nothing was credited, handle it by hand",
			"payment", p.ID, "expected_rial", p.PriceRial, "paid", sp.TotalAmount, "currency", sp.Currency, "charge_id", sp.ChargeID)
		p.LastError = fmt.Sprintf("paid %d %s, expected %d IRR: charge %s", sp.TotalAmount, sp.Currency, p.PriceRial, sp.ChargeID)
		_ = s.save(ctx, &p)
		return nil
	}
	p.Status, p.ChargeID, p.ProviderChargeID, p.PaidAt, p.LastError = store.PaymentPaid, sp.ChargeID, sp.ProviderChargeID, s.now().UTC(), ""
	if err := s.save(ctx, &p); err != nil {
		return err // not recorded: the update stays unconfirmed and arrives again
	}
	s.log.Info("bale payment confirmed", "payment", p.ID, "charge_id", p.ChargeID)
	if err := s.credit(ctx, &p); err != nil {
		return err
	}
	if p.Status != store.PaymentCredited && p.BaleChatID != 0 {
		s.reply(ctx, p.BaleChatID, msgPaidBut)
	}
	return nil
}

// credit puts a paid payment's credits in the buyer's wallet. Always called
// under the payment's lock. A failure to credit is not the caller's failure:
// the payment stays "paid" and the background pass credits it as soon as it can.
func (s *Service) credit(ctx context.Context, p *store.Payment) error {
	if p.Status == store.PaymentCredited {
		return nil
	}
	complete, reason, err := settle(ctx, p, s.cards, func(ctx context.Context, x store.Payment) error {
		x.UpdatedAt = s.now().UTC()
		return s.st.SavePayment(ctx, x)
	})
	switch {
	case err != nil:
		if ctx.Err() != nil {
			return nil
		}
		s.log.Warn("crediting a bale payment failed, it will be retried", "payment", p.ID, "error", err)
		p.LastError = err.Error()
		_ = s.save(ctx, p)
		return nil
	case !complete:
		s.log.Error("PAID BUT NOT FULLY CREDITED: add gift cards to the account that owns them", "payment", p.ID, "account", p.Account, "reason", reason)
		p.LastError = reason
		_ = s.save(ctx, p)
		return nil
	}
	p.Status, p.CreditedAt, p.LastError = store.PaymentCredited, s.now().UTC(), ""
	if err := s.save(ctx, p); err != nil {
		// Every part is done on record already, so the next pass finds nothing owed and closes it.
		s.log.Error("a credited payment could not be marked credited", "payment", p.ID, "error", err)
		return nil
	}
	s.log.Info("bale payment credited", "payment", p.ID, "account", p.Account, "credits", p.Credits)
	if p.BaleChatID != 0 {
		s.reply(ctx, p.BaleChatID, creditedText(p.Credits))
	}
	return nil
}

func (s *Service) save(ctx context.Context, p *store.Payment) error {
	p.UpdatedAt = s.now().UTC()
	return s.st.SavePayment(ctx, *p)
}

func (s *Service) setStatus(ctx context.Context, p *store.Payment, st store.PaymentStatus) {
	p.Status = st
	if err := s.save(ctx, p); err != nil {
		s.log.Warn("a payment's status could not be saved", "payment", p.ID, "error", err)
	}
}

// Reconcile finishes what was left half done: it credits what is paid but not
// credited, and closes what nobody paid in time. Safe to run at any time.
func (s *Service) Reconcile(ctx context.Context) int {
	open, err := s.st.OpenPayments(ctx)
	if err != nil {
		s.log.Warn("the open payments could not be listed", "error", err)
		return 0
	}
	for _, o := range open {
		func() {
			defer s.locks.lock(o.ID)()
			p, ok, err := s.st.Payment(ctx, o.ID)
			if err != nil || !ok {
				return
			}
			switch {
			case p.Status == store.PaymentPaid:
				_ = s.credit(ctx, &p)
			case (p.Status == store.PaymentPending || p.Status == store.PaymentInvoiced) && !s.now().Before(p.ExpiresAt):
				s.setStatus(ctx, &p, store.PaymentExpired)
			}
		}()
	}
	return len(open)
}

// ---- running ---------------------------------------------------------------

// Run serves until ctx ends: it learns the bot's name, then takes updates from
// Bale and runs the background pass.
func (s *Service) Run(ctx context.Context) {
	if !s.identify(ctx) {
		return
	}
	s.log.Info("bale payments are on", "bot", s.botName(), "packs", len(s.packs), "gift_cards", s.cards.count())
	var wg sync.WaitGroup
	wg.Add(2)
	go func() { defer wg.Done(); s.poll(ctx) }()
	go func() {
		defer wg.Done()
		for ctx.Err() == nil {
			s.Reconcile(ctx)
			s.sleep(ctx, time.Minute)
		}
	}()
	wg.Wait()
}

func (s *Service) identify(ctx context.Context) bool {
	for wait := time.Second; ctx.Err() == nil; wait = min(wait*2, time.Minute) {
		me, err := s.bale.GetMe(ctx)
		if err == nil && me.Username != "" {
			s.setBot(me.Username)
			return true
		}
		if err == nil {
			err = errors.New("the bot has no username")
		}
		var api *APIError
		if errors.As(err, &api) && api.Unauthorized() {
			s.log.Error("Bale refused ASEMAN_BALE_BOT_TOKEN: check the bot token (not the payment token)", "error", err)
		} else if ctx.Err() == nil {
			s.log.Warn("Bale could not be reached to start payments", "error", err)
		}
		s.sleep(ctx, wait)
	}
	return false
}

const (
	pollLimit   = 50
	pollTimeout = 20 // seconds Bale may hold a poll open
)

// poll takes updates from Bale one at a time, in order. It confirms an update
// (by asking for the next one) only after it was handled, and handling is
// idempotent, so an update that arrives again changes nothing.
func (s *Service) poll(ctx context.Context) {
	var offset int64
	backoff := time.Second
	for ctx.Err() == nil {
		began := s.now()
		ups, err := s.bale.GetUpdates(ctx, offset, pollLimit, pollTimeout)
		if err != nil {
			if ctx.Err() != nil {
				return
			}
			wait := backoff
			var api *APIError
			switch {
			case errors.As(err, &api) && api.Unauthorized():
				s.log.Error("Bale refused ASEMAN_BALE_BOT_TOKEN while polling", "error", err)
				wait = time.Minute
			case errors.As(err, &api) && strings.Contains(strings.ToLower(api.Description), "webhook"):
				s.log.Error("this bot has a webhook set, so Bale will not give it updates: remove the webhook or use a bot of its own for payments", "error", err)
				wait = time.Minute
			default:
				s.log.Warn("polling Bale failed", "error", err)
				backoff = min(backoff*2, 30*time.Second)
			}
			s.sleep(ctx, wait)
			continue
		}
		backoff = time.Second
		for _, u := range ups {
			s.process(ctx, u)
			if ctx.Err() != nil {
				return
			}
			offset = max(offset, u.UpdateID+1)
		}
		// A server that answers an empty poll at once (no long polling) must not be hammered.
		if len(ups) == 0 && s.now().Sub(began) < 2*time.Second {
			s.sleep(ctx, time.Second)
		}
	}
}

// process handles one update, trying again while the failure may pass. A
// payment confirmation is never given up on: dropping it would lose a sale.
func (s *Service) process(ctx context.Context, u Update) {
	critical := u.Message != nil && u.Message.SuccessfulPayment != nil
	for attempt := 1; ctx.Err() == nil; attempt++ {
		err := s.HandleUpdate(ctx, u)
		if err == nil {
			return
		}
		s.log.Error("a bale update could not be handled", "update", u.UpdateID, "attempt", attempt, "error", err)
		if !critical && attempt >= 5 {
			s.log.Error("giving up on a bale update", "update", u.UpdateID)
			return
		}
		s.sleep(ctx, min(time.Duration(attempt)*2*time.Second, 30*time.Second))
	}
}

// ---- small pieces ----------------------------------------------------------

const codeAlphabet = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ" // 32 symbols, none easily mistaken for another

// newCode makes a one-time code: 8 symbols, 40 bits.
func newCode() string {
	b := make([]byte, 8)
	if _, err := rand.Read(b); err != nil {
		panic("no randomness: " + err.Error())
	}
	for i := range b {
		b[i] = codeAlphabet[b[i]&31] // 32 divides 256: no bias
	}
	return string(b)
}

// normalizeCode reads a code as a person types it: any case, with dashes or
// spaces, in Persian or Arabic-Indic digits.
func normalizeCode(raw string) (string, bool) {
	var b strings.Builder
	for _, r := range raw {
		switch {
		case r == '-' || r == ' ' || r == '_':
			continue
		case r >= '۰' && r <= '۹':
			r = '0' + (r - '۰')
		case r >= '٠' && r <= '٩':
			r = '0' + (r - '٠')
		case r >= 'a' && r <= 'z':
			r -= 'a' - 'A'
		}
		if r > 127 {
			return "", false
		}
		b.WriteRune(r)
	}
	code := b.String()
	if len(code) != 8 {
		return "", false
	}
	for _, c := range code {
		if !strings.ContainsRune(codeAlphabet, c) {
			return "", false
		}
	}
	return code, true
}

func randomHex(n int) string {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		panic("no randomness: " + err.Error())
	}
	return hex.EncodeToString(b)
}

// keyedLock makes work on one key take turns. One gateway runs per database, so a lock in memory is enough.
type keyedLock struct {
	mu sync.Mutex
	m  map[string]*lockEntry
}

type lockEntry struct {
	mu sync.Mutex
	n  int
}

// lock waits for key and returns what releases it.
func (k *keyedLock) lock(key string) func() {
	k.mu.Lock()
	if k.m == nil {
		k.m = map[string]*lockEntry{}
	}
	e := k.m[key]
	if e == nil {
		e = &lockEntry{}
		k.m[key] = e
	}
	e.n++
	k.mu.Unlock()
	e.mu.Lock()
	return func() {
		e.mu.Unlock()
		k.mu.Lock()
		if e.n--; e.n == 0 {
			delete(k.m, key)
		}
		k.mu.Unlock()
	}
}

// failureLimiter stops one Bale account from guessing codes: a few wrong codes, then a pause.
type failureLimiter struct {
	mu   sync.Mutex
	hits map[int64][]time.Time
}

const (
	maxCodeFailures = 8
	failureWindow   = 10 * time.Minute
)

func (f *failureLimiter) recent(user int64, now time.Time) []time.Time {
	out := f.hits[user][:0]
	for _, t := range f.hits[user] {
		if now.Sub(t) < failureWindow {
			out = append(out, t)
		}
	}
	if len(out) == 0 {
		delete(f.hits, user)
	}
	return out
}

func (f *failureLimiter) blocked(user int64, now time.Time) bool {
	f.mu.Lock()
	defer f.mu.Unlock()
	return len(f.recent(user, now)) >= maxCodeFailures
}

func (f *failureLimiter) record(user int64, now time.Time) {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.hits == nil {
		f.hits = map[int64][]time.Time{}
	}
	f.hits[user] = append(f.recent(user, now), now)
}
