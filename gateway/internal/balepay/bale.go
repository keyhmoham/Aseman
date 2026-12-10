package balepay

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"
)

// The parts of Bale's Bot API this package uses. It is Telegram-shaped:
// POST https://tapi.bale.ai/bot<token>/<method> with a JSON body, answered
// {"ok":true,"result":…} or {"ok":false,"error_code":…,"description":…}.

// User is a Bale account.
type User struct {
	ID        int64  `json:"id"`
	IsBot     bool   `json:"is_bot"`
	FirstName string `json:"first_name"`
	Username  string `json:"username"`
}

// Chat is where a message was sent.
type Chat struct {
	ID   int64  `json:"id"`
	Type string `json:"type"`
}

// SuccessfulPayment is Bale's service message that a payment went through.
type SuccessfulPayment struct {
	Currency         string `json:"currency"`
	TotalAmount      int64  `json:"total_amount"`
	InvoicePayload   string `json:"invoice_payload"`
	ChargeID         string `json:"telegram_payment_charge_id"`
	ProviderChargeID string `json:"provider_payment_charge_id"`
}

// Message is a chat message (only the fields used here).
type Message struct {
	MessageID         int64              `json:"message_id"`
	From              *User              `json:"from"`
	Chat              Chat               `json:"chat"`
	Text              string             `json:"text"`
	SuccessfulPayment *SuccessfulPayment `json:"successful_payment"`
}

// PreCheckoutQuery is the last question Bale asks the bot before it takes money.
type PreCheckoutQuery struct {
	ID             string `json:"id"`
	From           User   `json:"from"`
	Currency       string `json:"currency"`
	TotalAmount    int64  `json:"total_amount"`
	InvoicePayload string `json:"invoice_payload"`
}

// Update is one thing that happened to the bot.
type Update struct {
	UpdateID         int64             `json:"update_id"`
	Message          *Message          `json:"message"`
	PreCheckoutQuery *PreCheckoutQuery `json:"pre_checkout_query"`
}

// LabeledPrice is one line of an invoice. Amounts are in Rial.
type LabeledPrice struct {
	Label  string `json:"label"`
	Amount int64  `json:"amount"`
}

// Invoice is what sendInvoice takes.
type Invoice struct {
	ChatID        int64          `json:"chat_id"`
	Title         string         `json:"title"`
	Description   string         `json:"description"`
	Payload       string         `json:"payload"`
	ProviderToken string         `json:"provider_token"`
	Prices        []LabeledPrice `json:"prices"`
}

// BotAPI is what the service needs of Bale; *Client is the real one.
type BotAPI interface {
	GetMe(ctx context.Context) (User, error)
	GetUpdates(ctx context.Context, offset int64, limit, timeoutSec int) ([]Update, error)
	SendMessage(ctx context.Context, chatID int64, text string) error
	SendInvoice(ctx context.Context, inv Invoice) (Message, error)
	AnswerPreCheckoutQuery(ctx context.Context, id string, ok bool, errorMessage string) error
}

// APIError is Bale refusing a call.
type APIError struct {
	Method      string
	Status      int // HTTP status
	Code        int // Bale's error_code
	Description string
}

func (e *APIError) Error() string {
	return fmt.Sprintf("bale %s: %s (http %d, code %d)", e.Method, e.Description, e.Status, e.Code)
}

// Unauthorized says the bot token was refused.
func (e *APIError) Unauthorized() bool { return e.Status == http.StatusUnauthorized || e.Code == 401 }

// Client calls Bale's Bot API.
type Client struct {
	BaseURL string
	Token   string
	HTTP    *http.Client
}

// NewClient makes a client for the bot with token.
func NewClient(baseURL, token string) *Client {
	return &Client{BaseURL: strings.TrimRight(baseURL, "/"), Token: token}
}

const maxResponse = 4 << 20

// call runs one method. Bale's URLs carry the bot token, and Go's own errors
// quote the URL, so no error from here is ever the transport's own: a token in
// a log line is a stolen bot.
func (c *Client) call(ctx context.Context, method string, params, out any, timeout time.Duration) error {
	body := []byte("{}")
	if params != nil {
		var err error
		if body, err = json.Marshal(params); err != nil {
			return fmt.Errorf("bale %s: %w", method, err)
		}
	}
	cl := c.HTTP
	if cl == nil {
		cl = &http.Client{Timeout: timeout}
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.BaseURL+"/bot"+c.Token+"/"+method, bytes.NewReader(body))
	if err != nil {
		return fmt.Errorf("bale %s: the request could not be made", method)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Accept", "application/json")
	resp, err := cl.Do(req)
	if err != nil {
		return fmt.Errorf("bale %s: %w", method, scrub(err, c.Token))
	}
	defer resp.Body.Close()
	raw, err := io.ReadAll(io.LimitReader(resp.Body, maxResponse))
	if err != nil {
		return fmt.Errorf("bale %s: reading the answer: %w", method, scrub(err, c.Token))
	}
	var env struct {
		OK          bool            `json:"ok"`
		Result      json.RawMessage `json:"result"`
		ErrorCode   int             `json:"error_code"`
		Description string          `json:"description"`
	}
	if jerr := json.Unmarshal(raw, &env); jerr != nil {
		return &APIError{Method: method, Status: resp.StatusCode, Description: "an answer that is not JSON"}
	}
	if !env.OK || resp.StatusCode >= 400 {
		d := env.Description
		if d == "" {
			d = http.StatusText(resp.StatusCode)
		}
		return &APIError{Method: method, Status: resp.StatusCode, Code: env.ErrorCode, Description: strings.ReplaceAll(d, c.Token, "…")}
	}
	if out != nil && len(env.Result) > 0 {
		if err := json.Unmarshal(env.Result, out); err != nil {
			return fmt.Errorf("bale %s: the answer was not what was expected", method)
		}
	}
	return nil
}

// scrub keeps what went wrong with a request and drops the URL it was made to.
func scrub(err error, token string) error {
	var ue *url.Error
	if errors.As(err, &ue) {
		err = ue.Err
	}
	if errors.Is(err, context.DeadlineExceeded) || errors.Is(err, context.Canceled) {
		return err
	}
	return errors.New(strings.ReplaceAll(err.Error(), token, "…"))
}

// GetMe says who the bot is.
func (c *Client) GetMe(ctx context.Context) (User, error) {
	var u User
	err := c.call(ctx, "getMe", nil, &u, 15*time.Second)
	return u, err
}

// GetUpdates asks for what happened since offset. With timeoutSec > 0 Bale may
// hold the call open until something happens (long polling).
func (c *Client) GetUpdates(ctx context.Context, offset int64, limit, timeoutSec int) ([]Update, error) {
	var ups []Update
	p := map[string]any{"limit": limit}
	if offset > 0 {
		p["offset"] = offset
	}
	if timeoutSec > 0 {
		p["timeout"] = timeoutSec
	}
	err := c.call(ctx, "getUpdates", p, &ups, time.Duration(timeoutSec+15)*time.Second)
	return ups, err
}

// SendMessage sends plain text.
func (c *Client) SendMessage(ctx context.Context, chatID int64, text string) error {
	return c.call(ctx, "sendMessage", map[string]any{"chat_id": chatID, "text": text}, nil, 15*time.Second)
}

// SendInvoice sends the buyer an invoice they can pay from the Bale wallet.
func (c *Client) SendInvoice(ctx context.Context, inv Invoice) (Message, error) {
	var m Message
	err := c.call(ctx, "sendInvoice", inv, &m, 20*time.Second)
	return m, err
}

// AnswerPreCheckoutQuery says whether Bale may take the money. It must be sent
// quickly after the query arrives.
func (c *Client) AnswerPreCheckoutQuery(ctx context.Context, id string, ok bool, errorMessage string) error {
	p := map[string]any{"pre_checkout_query_id": id, "ok": ok}
	if !ok {
		p["error_message"] = errorMessage
	}
	return c.call(ctx, "answerPreCheckoutQuery", p, nil, 10*time.Second)
}
