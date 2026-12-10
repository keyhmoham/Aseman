package balepay

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"regexp"
	"strings"
	"time"
)

// Cards spends gift cards onto wallets. *Decillion is the real one.
type Cards interface {
	// Charge spends amount ledger units of the card onto user's wallet. The same ref never credits twice:
	// a repeat answers Replayed with the original amount.
	Charge(ctx context.Context, code, user string, amount int64, ref string) (Charged, error)
}

// Charged is what Decillion answers to a gift card charge.
type Charged struct {
	Remaining int64 // what is left on the card
	Charged   int64
	Replayed  bool
}

// UpstreamError is Decillion refusing, or being out of reach.
type UpstreamError struct {
	Status    int
	Code      string
	Message   string
	Retryable bool
}

func (e *UpstreamError) Error() string { return "decillion: " + e.Message }

// Decillion is the developer-platform door: POST /v1/platform/{namespace}/{action}
// with `Authorization: Bearer dk_live_…`, acting as the account that owns the key.
type Decillion struct {
	BaseURL string
	Key     string
	HTTP    *http.Client
}

// Charge spends part of a gift card onto a user's wallet.
func (d *Decillion) Charge(ctx context.Context, code, user string, amount int64, ref string) (Charged, error) {
	var out struct {
		Card struct {
			Remaining json.Number `json:"remaining"`
		} `json:"card"`
		Charged  json.Number `json:"charged"`
		Replayed bool        `json:"replayed"`
	}
	if err := d.call(ctx, "finance", "giftcard_charge", map[string]any{"code": code, "user": user, "amount": amount, "ref": ref}, &out); err != nil {
		return Charged{}, err
	}
	rem, _ := out.Card.Remaining.Int64()
	got, err := out.Charged.Int64()
	if err != nil {
		got = amount
	}
	return Charged{Remaining: rem, Charged: got, Replayed: out.Replayed}, nil
}

func (d *Decillion) call(ctx context.Context, namespace, action string, payload, out any) error {
	body, _ := json.Marshal(payload)
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, strings.TrimRight(d.BaseURL, "/")+"/v1/platform/"+namespace+"/"+action, bytes.NewReader(body))
	if err != nil {
		return &UpstreamError{Message: "the request could not be made"}
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Accept", "application/json")
	req.Header.Set("Authorization", "Bearer "+d.Key)
	cl := d.HTTP
	if cl == nil {
		cl = &http.Client{Timeout: 20 * time.Second}
	}
	resp, err := cl.Do(req)
	if err != nil {
		// A cancelled context is the caller stopping, not Decillion being down.
		if errors.Is(err, context.Canceled) {
			return err
		}
		return &UpstreamError{Message: "unreachable: " + scrub(err, d.Key).Error(), Retryable: true}
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if resp.StatusCode/100 == 2 {
		if out != nil && len(raw) > 0 {
			dec := json.NewDecoder(bytes.NewReader(raw))
			dec.UseNumber()
			if err := dec.Decode(out); err != nil {
				return &UpstreamError{Status: resp.StatusCode, Message: "an answer that is not what was expected"}
			}
		}
		return nil
	}
	return decillionError(resp.StatusCode, raw)
}

var changedWhileSpent = regexp.MustCompile(`(?i)changed while it was being spent`)

// decillionError reads `{code, error}` (actions) and `{error:{code,message}}` (the platform door).
func decillionError(status int, raw []byte) *UpstreamError {
	var b struct {
		Code    string          `json:"code"`
		Message string          `json:"message"`
		Error   json.RawMessage `json:"error"`
	}
	_ = json.Unmarshal(raw, &b)
	code, msg := b.Code, b.Message
	if len(b.Error) > 0 {
		var nested struct {
			Code    string `json:"code"`
			Message string `json:"message"`
		}
		var plain string
		if json.Unmarshal(b.Error, &nested) == nil && (nested.Code != "" || nested.Message != "") {
			code, msg = nested.Code, nested.Message
		} else if json.Unmarshal(b.Error, &plain) == nil && plain != "" {
			msg = plain
		}
	}
	if msg == "" {
		msg = fmt.Sprintf("HTTP %d", status)
	}
	// Only outages and throttling are worth retrying; a refusal will refuse again.
	retry := status >= 500 || status == 429 || status == 408 || changedWhileSpent.MatchString(msg)
	return &UpstreamError{Status: status, Code: code, Message: msg, Retryable: retry}
}

var insufficientCard = regexp.MustCompile(`(?i)does not have that much left`)

// isInsufficient: the gift card cannot cover the amount.
func isInsufficient(err error) bool {
	var u *UpstreamError
	return errors.As(err, &u) && insufficientCard.MatchString(u.Message)
}

// isUnusable: the key cannot spend this card (unknown code, or issued to another account).
func isUnusable(err error) bool {
	var u *UpstreamError
	return errors.As(err, &u) && !u.Retryable && !isInsufficient(err) && (u.Status == 403 || u.Status == 404)
}
