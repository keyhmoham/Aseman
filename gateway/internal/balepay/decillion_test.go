package balepay

import (
	"context"
	"encoding/json"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func fakeNode(t *testing.T, status int, body string) (*Decillion, *struct {
	path, auth string
	body       map[string]any
}) {
	t.Helper()
	got := &struct {
		path, auth string
		body       map[string]any
	}{}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		got.path, got.auth = r.URL.Path, r.Header.Get("Authorization")
		raw, _ := io.ReadAll(r.Body)
		_ = json.Unmarshal(raw, &got.body)
		w.WriteHeader(status)
		_, _ = io.WriteString(w, body)
	}))
	t.Cleanup(srv.Close)
	return &Decillion{BaseURL: srv.URL + "/", Key: "dk_live_key"}, got
}

func TestGiftCardChargeIsTheDocumentedCall(t *testing.T) {
	d, got := fakeNode(t, 200, `{"card":{"remaining":95000000},"charged":5000000,"replayed":false}`)
	res, err := d.Charge(context.Background(), "GC-AAAA", acct, 5_000_000, "bale:p1:0")
	if err != nil || res.Remaining != 95_000_000 || res.Charged != 5_000_000 || res.Replayed {
		t.Fatalf("%+v %v", res, err)
	}
	if got.path != "/v1/platform/finance/giftcard_charge" || got.auth != "Bearer dk_live_key" {
		t.Fatalf("%s %s", got.path, got.auth)
	}
	if got.body["code"] != "GC-AAAA" || got.body["user"] != acct || got.body["amount"] != float64(5_000_000) || got.body["ref"] != "bale:p1:0" {
		t.Fatalf("%v", got.body)
	}
}

func TestAReplayedChargeIsReportedAsSuch(t *testing.T) {
	d, _ := fakeNode(t, 200, `{"card":{"remaining":1},"charged":5000000,"replayed":true}`)
	res, err := d.Charge(context.Background(), "GC-A", acct, 5_000_000, "r")
	if err != nil || !res.Replayed || res.Charged != 5_000_000 {
		t.Fatalf("%+v %v", res, err)
	}
}

func TestDecillionsErrorShapesAreRead(t *testing.T) {
	for name, c := range map[string]struct {
		status       int
		body         string
		insufficient bool
		unusable     bool
		retryable    bool
	}{
		"an action error that is short":     {400, `{"code":"FINANCE","error":"the gift card does not have that much left"}`, true, false, false},
		"a platform-door error":             {400, `{"error":{"code":"FINANCE","message":"the gift card does not have that much left"}}`, true, false, false},
		"a card this key cannot spend":      {403, `{"error":{"code":"FORBIDDEN","message":"that gift card belongs to another account"}}`, false, true, false},
		"an unknown card":                   {404, `{"code":"NOT_FOUND","error":"gift card not found"}`, false, true, false},
		"a conflict that passes":            {409, `{"code":"CONFLICT","error":"the gift card changed while it was being spent; try again"}`, false, false, true},
		"an outage":                         {503, `upstream down`, false, false, true},
		"throttling":                        {429, `{"error":"slow down"}`, false, false, true},
		"an invalid request is not retried": {400, `{"code":"INVALID_ARGUMENT","error":"amount must be positive"}`, false, false, false},
	} {
		d, _ := fakeNode(t, c.status, c.body)
		_, err := d.Charge(context.Background(), "GC-A", acct, 1, "r")
		up, ok := err.(*UpstreamError)
		if !ok {
			t.Errorf("%s: %#v", name, err)
			continue
		}
		if isInsufficient(err) != c.insufficient || isUnusable(err) != c.unusable || up.Retryable != c.retryable {
			t.Errorf("%s: insufficient=%v unusable=%v retryable=%v (%+v)", name, isInsufficient(err), isUnusable(err), up.Retryable, up)
		}
	}
}

func TestTheKeyNeverAppearsInAnUnreachableError(t *testing.T) {
	d := &Decillion{BaseURL: "http://127.0.0.1:1", Key: "dk_live_SECRETKEY"}
	_, err := d.Charge(context.Background(), "GC-A", acct, 1, "r")
	up, ok := err.(*UpstreamError)
	if !ok || !up.Retryable {
		t.Fatalf("an unreachable node is retryable: %#v", err)
	}
	if strings.Contains(err.Error(), "SECRETKEY") {
		t.Fatal("the key leaked")
	}
}

func TestThePoolProbesACardThatRefusedALargeAmount(t *testing.T) {
	cards := newCards(map[string]int64{"GC-A": 3_000_000, "GC-B": 100_000_000})
	p := newPool([]string{"GC-A", "GC-B"}, cards, slog.Default())
	ctx := context.Background()

	id, amt, ok := p.choose(5_000_000)
	if !ok || amt != 5_000_000 {
		t.Fatalf("%s %d %v", id, amt, ok)
	}
	// Card A cannot cover 5M: refused, so it is now only bounded.
	if out, err := p.charge(ctx, id, acct, amt, "r0"); err != nil || out != insufficient {
		t.Fatalf("%v %v", out, err)
	}
	// Next the pool must not ask A for the same amount again; it probes with one unit, or goes to B.
	id2, amt2, ok := p.choose(5_000_000)
	if !ok || (id2 == id && amt2 != 1) {
		t.Fatalf("asked the refusing card for %d again: %s", amt2, id2)
	}
}

func TestACardThatCannotBeSpentIsSetAside(t *testing.T) {
	cards := newCards(map[string]int64{"GC-B": 100_000_000}) // "GC-A" is unknown to Decillion
	p := newPool([]string{"GC-A", "GC-B"}, cards, slog.Default())
	id, amt, _ := p.choose(10)
	if out, err := p.charge(context.Background(), id, acct, amt, "r0"); err != nil || out != unusable {
		t.Fatalf("%v %v", out, err)
	}
	id2, _, ok := p.choose(10)
	if !ok || id2 == id {
		t.Fatalf("the unusable card must not be chosen again: %s", id2)
	}
}
