package api

import (
	"context"
	"strings"
	"testing"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/balepay"
)

// fakePay stands in for the Bale payment service and records who asked.
type fakePay struct {
	accounts []string
	err      error
}

func (f *fakePay) Info() balepay.Info {
	return balepay.Info{Enabled: true, Currency: "IRT", Bot: "aseman_pay_bot", Packs: []balepay.PackView{{ID: "c500", Credits: 500, PriceToman: 500000}}}
}

func (f *fakePay) Checkout(_ context.Context, account, pack string) (*balepay.Checkout, error) {
	f.accounts = append(f.accounts, account)
	if f.err != nil {
		return nil, f.err
	}
	if pack != "c500" {
		return nil, balepay.ErrUnknownPack
	}
	return &balepay.Checkout{
		Payment: balepay.View{ID: "p1", Status: "pending", Credits: 500, PriceToman: 500000, ExpiresAt: time.Unix(2_000_000_000, 0).UTC()},
		Code:    "ABCD-2345", Bot: "aseman_pay_bot", BotURL: "https://ble.ir/aseman_pay_bot", StartURL: "https://ble.ir/aseman_pay_bot?start=ABCD2345",
	}, nil
}

func (f *fakePay) Status(_ context.Context, account, id string) (*balepay.View, error) {
	f.accounts = append(f.accounts, account)
	if id != "p1" || account != acctA {
		return nil, balepay.ErrNotFound
	}
	return &balepay.View{ID: "p1", Status: "credited", Credits: 500}, nil
}

func TestBalePaymentsAreOffUntilSetUp(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	code, out := r.do(t, "GET", "/payments/bale", tok, nil)
	if code != 200 || out["enabled"] != false {
		t.Fatalf("the app must be able to ask and hear 'off': %d %v", code, out)
	}
	for _, c := range []struct{ method, path string }{{"POST", "/payments/bale/checkout"}, {"GET", "/payments/bale/p1"}} {
		code, out := r.do(t, c.method, c.path, tok, map[string]any{"pack_id": "c500"})
		if code != 503 || errCode(out) != "payments_disabled" {
			t.Errorf("%s %s: %d %v", c.method, c.path, code, out)
		}
	}
}

func TestACheckoutIsForTheSignedInAccountOnly(t *testing.T) {
	pay := &fakePay{}
	r := newRig(t, func(s *Server) { s.BalePay = pay })
	tok := r.login(t, acctA)

	code, out := r.do(t, "GET", "/payments/bale", tok, nil)
	if code != 200 || out["enabled"] != true || out["bot"] != "aseman_pay_bot" {
		t.Fatalf("%d %v", code, out)
	}
	// Whatever the body says, the account is the session's: a client cannot buy for, or look at, another account's payment through a field.
	code, out = r.do(t, "POST", "/payments/bale/checkout", tok, map[string]any{"pack_id": "c500", "account": acctB})
	if code != 201 {
		t.Fatalf("%d %v", code, out)
	}
	if len(pay.accounts) != 1 || pay.accounts[0] != acctA {
		t.Fatalf("the service was asked for %v", pay.accounts)
	}
	if out["code"] != "ABCD-2345" || !strings.Contains(out["start_url"].(string), "start=ABCD2345") || out["payment"].(map[string]any)["status"] != "pending" {
		t.Fatalf("%v", out)
	}
	for _, leak := range []string{"account", "bale_user_id", "charge", "gift", "card"} {
		for k := range out["payment"].(map[string]any) {
			if strings.Contains(k, leak) {
				t.Errorf("a payment view must not expose %q", k)
			}
		}
	}
}

func TestPaymentErrorsAreMappedToStatuses(t *testing.T) {
	pay := &fakePay{}
	r := newRig(t, func(s *Server) { s.BalePay = pay })
	tok := r.login(t, acctA)
	if code, out := r.do(t, "POST", "/payments/bale/checkout", tok, map[string]any{"pack_id": "c1"}); code != 400 || errCode(out) != "unknown_pack" {
		t.Fatalf("%d %v", code, out)
	}
	if code, out := r.do(t, "POST", "/payments/bale/checkout", tok, "{not json"); code != 400 {
		t.Fatalf("%d %v", code, out)
	}
	pay.err = balepay.ErrNotReady
	if code, out := r.do(t, "POST", "/payments/bale/checkout", tok, map[string]any{"pack_id": "c500"}); code != 503 || errCode(out) != "payments_starting" {
		t.Fatalf("%d %v", code, out)
	}
	pay.err = context.DeadlineExceeded
	if code, _ := r.do(t, "POST", "/payments/bale/checkout", tok, map[string]any{"pack_id": "c500"}); code != 504 {
		t.Fatalf("%d", code)
	}
	pay.err = errBoom
	code, out := r.do(t, "POST", "/payments/bale/checkout", tok, map[string]any{"pack_id": "c500"})
	if code != 500 || strings.Contains(out["error"].(map[string]any)["message"].(string), "boom") {
		t.Fatalf("an internal error must not reach the client: %d %v", code, out)
	}
}

var errBoom = &boomError{}

type boomError struct{}

func (*boomError) Error() string { return "boom: secret database detail" }

func TestAPaymentIsVisibleToItsOwnerOnly(t *testing.T) {
	r := newRig(t, func(s *Server) { s.BalePay = &fakePay{} })
	a, b := r.login(t, acctA), r.login(t, acctB)
	if code, out := r.do(t, "GET", "/payments/bale/p1", a, nil); code != 200 || out["status"] != "credited" {
		t.Fatalf("%d %v", code, out)
	}
	if code, out := r.do(t, "GET", "/payments/bale/p1", b, nil); code != 404 || errCode(out) != "not_found" {
		t.Fatalf("another account must get 'no such payment': %d %v", code, out)
	}
}

func TestCheckoutAttemptsAreRateLimitedPerAccount(t *testing.T) {
	r := newRig(t, func(s *Server) { s.BalePay = &fakePay{} })
	a, b := r.login(t, acctA), r.login(t, acctB)
	var last int
	for i := 0; i < 12; i++ {
		last, _ = r.do(t, "POST", "/payments/bale/checkout", a, map[string]any{"pack_id": "c500"})
	}
	if last != 429 {
		t.Fatalf("hammering checkout must be limited, last status %d", last)
	}
	if code, _ := r.do(t, "POST", "/payments/bale/checkout", b, map[string]any{"pack_id": "c500"}); code != 201 {
		t.Fatalf("one account's limit must not block another's: %d", code)
	}
}
