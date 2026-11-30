package bridge

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// fakeDiscord answers like mautrix-discord's provisioning API (provisioning.go).
func fakeDiscord(t *testing.T) (*DiscordLegacy, *[]string) {
	t.Helper()
	var seen []string
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		b, _ := io.ReadAll(r.Body)
		seen = append(seen, r.Method+" "+r.URL.Path+" "+string(b))
		if r.Header.Get("Authorization") != "Bearer "+secret || r.URL.Query().Get("user_id") != alice {
			w.WriteHeader(401)
			_, _ = w.Write([]byte(`{"error":"Invalid auth token","errcode":"M_UNKNOWN_TOKEN"}`))
			return
		}
		switch r.URL.Path {
		case "/_matrix/provision/v1/ping":
			_, _ = w.Write([]byte(`{"mxid":"` + alice + `","discord":{"logged_in":true,"connected":true,"id":"1234"}}`))
		case "/_matrix/provision/v1/login/token":
			if strings.Contains(string(b), "badtoken") {
				w.WriteHeader(401)
				_, _ = w.Write([]byte(`{"success":false,"error":"Failed to connect to Discord","errcode":"FI.MAU.DISCORD.POST_LOGIN_CONNECTION_FAILED"}`))
				return
			}
			_, _ = w.Write([]byte(`{"success":true,"id":"1234","username":"ann","discriminator":"0"}`))
		case "/_matrix/provision/v1/logout":
			_, _ = w.Write([]byte(`{"success":true,"status":"Logged out successfully."}`))
		default:
			w.WriteHeader(404)
		}
	}))
	t.Cleanup(srv.Close)
	return NewDiscordLegacy(Entry{Platform: "discord", URL: srv.URL, Secret: secret, Protocol: "discord-legacy"}), &seen
}

func TestDiscordLegacyIsPresentedLikeAnyOtherBridge(t *testing.T) {
	d, seen := fakeDiscord(t)
	ctx := context.Background()
	st, err := d.Status(ctx, alice)
	if err != nil || st.NetworkID != "discord" || len(st.Flows) != 1 || len(st.Logins) != 1 || st.Logins[0].ID != "1234" || st.Logins[0].State != "CONNECTED" {
		t.Fatalf("%+v %v", st, err)
	}
	step, err := d.StartLogin(ctx, alice, "token")
	if err != nil || step.Type != "user_input" || len(step.Fields) != 1 || step.Fields[0].ID != "token" {
		t.Fatalf("%+v %v", step, err)
	}
	done, err := d.SubmitStep(ctx, alice, step.ProcessID, step.StepID, "user_input", []byte(`{"token":"  abc  "}`))
	if err != nil || done.Type != "complete" || done.LoginID != "1234" {
		t.Fatalf("%+v %v", done, err)
	}
	if got := (*seen)[len(*seen)-1]; !strings.Contains(got, `{"token":"abc"}`) {
		t.Fatalf("the token must be trimmed and sent in the bridge's own shape: %s", got)
	}
	if err := d.Logout(ctx, alice, "1234"); err != nil {
		t.Fatal(err)
	}
}

func TestDiscordLegacyErrorsAndLimits(t *testing.T) {
	d, _ := fakeDiscord(t)
	ctx := context.Background()
	var be *Error
	if _, err := d.SubmitStep(ctx, alice, "p", "s", "user_input", []byte(`{"token":"badtoken"}`)); !errors.As(err, &be) || be.Code != "FI.MAU.DISCORD.POST_LOGIN_CONNECTION_FAILED" {
		t.Fatalf("the bridge's own error code must survive: %v", err)
	}
	// Discord refusing a token is the person's to fix (400), not the gateway's secret being refused (401, which
	// the API reports as a fault in the setup).
	if be.Status != 400 || !strings.Contains(be.Message, "did not accept that token") {
		t.Fatalf("a refused token must read as the person's, not as a setup fault: %+v", be)
	}
	if _, err := d.SubmitStep(ctx, alice, "p", "s", "user_input", []byte(`{}`)); !errors.As(err, &be) || be.Code != "M_MISSING_PARAM" {
		t.Fatalf("an empty token must be refused before it reaches Discord: %v", err)
	}
	if _, err := d.SubmitStep(ctx, alice, "p", "s", "cookies", nil); err == nil {
		t.Fatal("only user_input is understood")
	}
	if _, err := d.StartLogin(ctx, alice, "qr"); err == nil {
		t.Fatal("QR is not offered, so it must not start")
	}
	for _, err := range []error{
		func() error { _, e := d.Contacts(ctx, alice, ""); return e }(),
		func() error { _, e := d.Search(ctx, alice, "", "x"); return e }(),
		func() error { _, e := d.CreateDM(ctx, alice, "", "x"); return e }(),
	} {
		if !errors.Is(err, ErrUnsupported) {
			t.Fatalf("legacy discord has no contacts, search or chat creation: %v", err)
		}
	}
	if (d.Features() != Features{}) {
		t.Fatal("features must say so")
	}
}

func TestConnectPicksTheProtocol(t *testing.T) {
	for proto, want := range map[string]string{"": "*bridge.Mega", "megabridge": "*bridge.Mega", "discord-legacy": "*bridge.DiscordLegacy"} {
		p, err := Connect(Entry{Platform: "x", URL: "http://x", Secret: "s", Protocol: proto})
		if err != nil {
			t.Fatal(err)
		}
		if got := typeName(p); got != want {
			t.Errorf("%q -> %s want %s", proto, got, want)
		}
	}
	if _, err := Connect(Entry{Platform: "x", Protocol: "carrier-pigeon"}); err == nil {
		t.Fatal("an unknown protocol must be refused")
	}
}

func typeName(p Provisioner) string {
	switch p.(type) {
	case *Mega:
		return "*bridge.Mega"
	case *DiscordLegacy:
		return "*bridge.DiscordLegacy"
	}
	return "?"
}
