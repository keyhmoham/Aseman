package identity

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"
)

const acct = "0000000000000001abcdefabcdefabcd"

// fakeNode behaves like the Decillion node for /v1/auth/whoami: it accepts a
// known signature once (the nonce guard) and rejects everything else.
func fakeNode(t *testing.T, kind string) *httptest.Server {
	t.Helper()
	var mu sync.Mutex
	seen := map[string]bool{}
	return httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || r.URL.Path != "/v1/auth/whoami" {
			http.NotFound(w, r)
			return
		}
		mu.Lock()
		defer mu.Unlock()
		nonce := r.Header.Get(headerNonce)
		if r.Header.Get("Authorization") != "Bearer good" || r.Header.Get(headerSignature) != "sig" || seen[nonce] {
			w.WriteHeader(http.StatusUnauthorized)
			_, _ = w.Write([]byte(`{"code":"UNAUTHENTICATED"}`))
			return
		}
		seen[nonce] = true
		_ = json.NewEncoder(w).Encode(map[string]string{"id": strings.ToUpper(acct), "kind": kind})
	}))
}

func goodProof(nonce string) Proof {
	return Proof{Authorization: "Bearer good", Nonce: nonce, Timestamp: "1", Signature: "sig"}
}

func TestVerifyAcceptsAGoodProofOnceAndLowercasesTheID(t *testing.T) {
	srv := fakeNode(t, "user")
	defer srv.Close()
	v := &Verifier{NodeURL: srv.URL}
	id, err := v.Verify(context.Background(), goodProof("n1"))
	if err != nil || id != acct {
		t.Fatalf("got %q, %v", id, err)
	}
	if _, err := v.Verify(context.Background(), goodProof("n1")); !errors.Is(err, ErrInvalidProof) {
		t.Fatalf("a replayed proof must be refused, got %v", err)
	}
}

func TestVerifyRefusesBadProofsAndNonPeople(t *testing.T) {
	srv := fakeNode(t, "user")
	defer srv.Close()
	v := &Verifier{NodeURL: srv.URL}
	bad := goodProof("n2")
	bad.Signature = "forged"
	if _, err := v.Verify(context.Background(), bad); !errors.Is(err, ErrInvalidProof) {
		t.Fatalf("forged: %v", err)
	}
	if _, err := v.Verify(context.Background(), Proof{}); !errors.Is(err, ErrInvalidProof) {
		t.Fatalf("empty: %v", err)
	}
	bots := fakeNode(t, "bot")
	defer bots.Close()
	if _, err := (&Verifier{NodeURL: bots.URL}).Verify(context.Background(), goodProof("n3")); !errors.Is(err, ErrNotAPerson) {
		t.Fatalf("a bot must not get a session: %v", err)
	}
}

func TestVerifyDistinguishesAnUnreachableNode(t *testing.T) {
	srv := fakeNode(t, "user")
	url := srv.URL
	srv.Close()
	if _, err := (&Verifier{NodeURL: url}).Verify(context.Background(), goodProof("n4")); !errors.Is(err, ErrNodeUnreachable) {
		t.Fatalf("want ErrNodeUnreachable, got %v", err)
	}
}

func TestVerifyRefusesAnAccountIDThatCouldInjectIntoAMXID(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write([]byte(`{"id":"evil:other.server","kind":"user"}`))
	}))
	defer srv.Close()
	if _, err := (&Verifier{NodeURL: srv.URL}).Verify(context.Background(), goodProof("n5")); !errors.Is(err, ErrInvalidProof) {
		t.Fatalf("want ErrInvalidProof, got %v", err)
	}
}

func TestSessionsRoundTripExpireAndResistTampering(t *testing.T) {
	now := time.Unix(1_800_000_000, 0)
	s := &Sessions{Secret: []byte(strings.Repeat("k", 32)), TTL: time.Hour, Now: func() time.Time { return now }}
	tok, exp, err := s.Issue(acct)
	if err != nil || !exp.Equal(now.Add(time.Hour)) {
		t.Fatalf("issue: %v %v", exp, err)
	}
	if got, err := s.Check(tok); err != nil || got != acct {
		t.Fatalf("check: %q %v", got, err)
	}
	// Another secret cannot forge or validate.
	other := &Sessions{Secret: []byte(strings.Repeat("z", 32)), TTL: time.Hour, Now: s.Now}
	if _, err := other.Check(tok); !errors.Is(err, ErrBadSession) {
		t.Fatalf("a different secret must not validate: %v", err)
	}
	// Swapping the payload for another account breaks the signature.
	forged, _, _ := other.Issue("1111111111111111aaaaaaaaaaaaaaaa")
	payload, _, _ := strings.Cut(forged, ".")
	_, sig, _ := strings.Cut(tok, ".")
	if _, err := s.Check(payload + "." + sig); !errors.Is(err, ErrBadSession) {
		t.Fatalf("tampered payload accepted: %v", err)
	}
	now = now.Add(2 * time.Hour)
	if _, err := s.Check(tok); !errors.Is(err, ErrExpired) {
		t.Fatalf("want ErrExpired, got %v", err)
	}
	for _, junk := range []string{"", ".", "a.b", "nodot", strings.Repeat("x", 10) + "."} {
		if _, err := s.Check(junk); err == nil {
			t.Fatalf("junk %q accepted", junk)
		}
	}
}

func TestIssueRefusesWeakSecretsAndBadAccounts(t *testing.T) {
	if _, _, err := (&Sessions{Secret: []byte("short"), TTL: time.Hour}).Issue(acct); err == nil {
		t.Fatal("a short secret must be refused")
	}
	if _, _, err := (&Sessions{Secret: []byte(strings.Repeat("k", 32)), TTL: time.Hour}).Issue("../../x"); err == nil {
		t.Fatal("a bad account must be refused")
	}
}

func TestMXIDRoundTrip(t *testing.T) {
	m := MXID(acct, "aseman.test")
	if m != "@aseman_"+acct+":aseman.test" {
		t.Fatal(m)
	}
	if id, ok := AccountOf(m, "aseman.test"); !ok || id != acct {
		t.Fatal("round trip failed")
	}
	for _, bad := range []string{"@telegram_x:aseman.test", "@aseman_zz:aseman.test", "@aseman_" + acct + ":other"} {
		if _, ok := AccountOf(bad, "aseman.test"); ok {
			t.Fatalf("%s must not be an Aseman account", bad)
		}
	}
}
