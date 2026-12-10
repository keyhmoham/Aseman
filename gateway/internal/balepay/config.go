// Package balepay sells Aseman credits through a Bale bot's payment service
// (پرداخت بازو), and credits the buyer's Decillion wallet from gift cards.
//
//	Aseman app ──POST /payments/bale/checkout──▶ gateway   a payment + a one-time code
//	app opens the bot (…?start=CODE) ───────────▶ Bale ───▶ gateway (getUpdates)
//	gateway ──sendInvoice──▶ the buyer's Bale chat, who pays with the Bale wallet
//	Bale ──pre_checkout_query / successful_payment──▶ gateway (getUpdates)
//	gateway ──finance/giftcard_charge──▶ Decillion          the buyer's wallet is credited
//
// The gateway only ever *asks* Bale for updates (long polling with the bot's own
// token). It never opens a webhook, so nobody can post a forged "payment
// succeeded" to it: every update it believes arrived over a connection it made.
//
// The design, money handling and failure behaviour mirror Quyi's ZarinPal
// server: the server owns prices, a payment is verified before it counts, the
// settlement plan is saved before each gift card charge, and every charge
// carries a fixed ref that Decillion treats as idempotent.
package balepay

import (
	"errors"
	"fmt"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// UnitsPerCredit is how many ledger units one credit is worth (1 credit = 1 US cent).
const UnitsPerCredit int64 = 10_000

// Config is the payment settings, read from the environment. Its secrets are
// never logged and never sent to a client.
type Config struct {
	// BotToken is the Bale bot's API token (from @botfather). Every call to Bale carries it in the URL.
	BotToken string
	// PayToken is the bot's payment token (توکن پرداخت بازو), sent as provider_token with each invoice.
	PayToken string
	// APIURL is Bale's Bot API.
	APIURL string

	// DecillionKey is the API key (Platform: Write) of the Decillion account that owns the gift cards.
	DecillionKey string
	// GiftCards are the codes of gift cards issued to that account. Each purchase is spent from them, in order.
	GiftCards []string

	// TomanPerCredit is what one credit costs, in Toman.
	TomanPerCredit int64
	// PackCredits are the packs on sale, in whole credits.
	PackCredits []int64

	// TTL is how long a checkout, and then its invoice, stays payable.
	TTL time.Duration
}

// Getenv is os.Getenv, replaceable in tests.
type Getenv func(string) string

// Environment variable names.
const (
	EnvBotToken     = "ASEMAN_BALE_BOT_TOKEN"
	EnvPayToken     = "ASEMAN_BALE_PAY_TOKEN"
	EnvAPIURL       = "ASEMAN_BALE_API_URL"
	EnvDecillionKey = "ASEMAN_BALE_DECILLION_API_KEY"
	EnvGiftCards    = "ASEMAN_BALE_GIFT_CARD_CODES"
	EnvTomanPerCr   = "ASEMAN_BALE_TOMAN_PER_CREDIT"
	EnvPackCredits  = "ASEMAN_BALE_PACK_CREDITS"
)

const (
	defaultAPIURL      = "https://tapi.bale.ai"
	defaultPackCredits = "500,1000,2500,5000"
	// maxPackCredits keeps every amount far from overflow and from a typo that would be a very large charge.
	maxPackCredits = 1_000_000
	maxTomanPerCr  = 10_000_000
	// DefaultTTL is how long a buyer has to open the bot, and then to pay.
	DefaultTTL = 30 * time.Minute
)

// LoadConfig reads the payment settings. It returns nil when none of the
// ASEMAN_BALE_* secrets is set (payments are off). When any is set, all that are
// needed must be valid, and every problem is reported at once.
func LoadConfig(get Getenv) (*Config, []error) {
	val := func(k string) string { return strings.TrimSpace(get(k)) }
	if val(EnvPayToken) == "" && val(EnvBotToken) == "" && val(EnvDecillionKey) == "" && val(EnvGiftCards) == "" {
		return nil, nil
	}
	c := &Config{
		BotToken:     val(EnvBotToken),
		PayToken:     val(EnvPayToken),
		APIURL:       strings.TrimRight(val(EnvAPIURL), "/"),
		DecillionKey: val(EnvDecillionKey),
		TTL:          DefaultTTL,
	}
	if c.APIURL == "" {
		c.APIURL = defaultAPIURL
	}
	var problems []error
	need := func(k, why string) {
		problems = append(problems, fmt.Errorf("%s is required for Bale payments (%s)", k, why))
	}
	if c.PayToken == "" {
		need(EnvPayToken, "the payment token from @botfather, sent with every invoice")
	}
	if c.BotToken == "" {
		need(EnvBotToken, "the bot's API token: the payment token alone cannot call Bale")
	}
	if c.DecillionKey == "" {
		need(EnvDecillionKey, "an API key of the account that owns the gift cards")
	}
	if u, err := url.Parse(c.APIURL); err != nil || (u.Scheme != "https" && u.Scheme != "http") || u.Host == "" {
		problems = append(problems, fmt.Errorf("%s must be an http(s) URL, got %q", EnvAPIURL, c.APIURL))
	}
	for _, code := range strings.FieldsFunc(val(EnvGiftCards), func(r rune) bool { return r == ',' || r == ' ' || r == '\n' }) {
		c.GiftCards = append(c.GiftCards, strings.ToUpper(code))
	}
	if len(c.GiftCards) == 0 {
		need(EnvGiftCards, "the GC-… codes an admin issued to that account; credits are spent from them")
	}
	c.GiftCards = unique(c.GiftCards)

	switch raw := val(EnvTomanPerCr); {
	case raw == "":
		// No default on purpose: a wrong price is money lost, so the operator must state it.
		need(EnvTomanPerCr, "what one credit costs in Toman")
	default:
		n, err := strconv.ParseInt(raw, 10, 64)
		if err != nil || n < 1 || n > maxTomanPerCr {
			problems = append(problems, fmt.Errorf("%s must be a whole number of Toman between 1 and %d, got %q", EnvTomanPerCr, maxTomanPerCr, raw))
		} else {
			c.TomanPerCredit = n
		}
	}

	packs := val(EnvPackCredits)
	if packs == "" {
		packs = defaultPackCredits
	}
	for _, f := range strings.Split(packs, ",") {
		f = strings.TrimSpace(f)
		if f == "" {
			continue
		}
		n, err := strconv.ParseInt(f, 10, 64)
		if err != nil || n < 1 || n > maxPackCredits {
			problems = append(problems, fmt.Errorf("%s: %q is not a whole number of credits between 1 and %d", EnvPackCredits, f, maxPackCredits))
			continue
		}
		c.PackCredits = append(c.PackCredits, n)
	}
	if len(c.PackCredits) == 0 && !hasProblemFor(problems, EnvPackCredits) {
		problems = append(problems, fmt.Errorf("%s must list at least one pack", EnvPackCredits))
	}
	if len(problems) > 0 {
		return nil, []error{errors.Join(problems...)}
	}
	return c, nil
}

func hasProblemFor(problems []error, key string) bool {
	for _, p := range problems {
		if strings.Contains(p.Error(), key) {
			return true
		}
	}
	return false
}

func unique(in []string) []string {
	seen := map[string]bool{}
	var out []string
	for _, s := range in {
		if !seen[s] {
			seen[s] = true
			out = append(out, s)
		}
	}
	return out
}
