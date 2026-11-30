package bridge

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"sync/atomic"
	"testing"
)

const (
	secret = "provisioning_secret_0123456789"
	alice  = "@aseman_0000000000000001abcdefabcdefabcd:s.test"
)

// fakeBridge is a megabridge: it checks the secret and user_id on every call
// and serves the version the test chooses.
type fakeBridge struct {
	srv      *httptest.Server
	v4       bool
	calls    atomic.Int32
	lastBody string
	lastPath string
	lastRaw  string // the path as it was on the wire, still escaped
}

func newFake(t *testing.T, v4 bool) *fakeBridge {
	t.Helper()
	f := &fakeBridge{v4: v4}
	f.srv = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		if r.URL.Path == "/_matrix/mau/ready" {
			_, _ = w.Write([]byte(`{}`))
			return
		}
		f.calls.Add(1)
		if r.Header.Get("Authorization") != "Bearer "+secret {
			w.WriteHeader(401)
			_, _ = w.Write([]byte(`{"errcode":"M_UNKNOWN_TOKEN","error":"Invalid auth token"}`))
			return
		}
		if r.URL.Query().Get("user_id") != alice {
			w.WriteHeader(403)
			_, _ = w.Write([]byte(`{"errcode":"M_FORBIDDEN","error":"wrong user"}`))
			return
		}
		b, _ := io.ReadAll(r.Body)
		f.lastBody, f.lastPath, f.lastRaw = string(b), r.URL.Path, r.URL.EscapedPath()
		p := strings.TrimPrefix(r.URL.Path, "/_matrix/provision")
		if strings.HasPrefix(p, "/v4") && !f.v4 {
			w.WriteHeader(404)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED","error":"Unrecognized endpoint"}`))
			return
		}
		p = "/" + strings.SplitN(strings.TrimPrefix(p, "/"), "/", 2)[1]
		switch {
		case p == "/whoami":
			_, _ = w.Write([]byte(`{"network":{"displayname":"Fake","network_id":"fake"},"login_flows":[{"id":"phone","name":"Phone Number","description":{"text":"Use your phone","key":"x"}}],
			 "bridge_bot":"@fakebot:s.test","command_prefix":"!f","logins":[{"id":"L1","name":"","state":{"state_event":"CONNECTED"},"profile":{"phone":"+1555","name":"Ann"}}]}`))
		case strings.HasPrefix(p, "/login/start/qr"):
			_, _ = w.Write([]byte(`{"login_id":"P1","type":"display_and_wait","step_id":"fi.mau.fake.qr","display_and_wait":{"type":"qr","data":"2@abc","can_cancel":true},"instructions":{"text":"Scan this"}}`))
		case strings.HasPrefix(p, "/login/start/phone"):
			_, _ = w.Write([]byte(`{"login_id":"P2","type":"user_input","step_id":"fi.mau.fake.phone","instructions":"","user_input":{"fields":[{"type":"phone_number","id":"fi.mau.fake.phone","name":"Phone","description":"Include +","options":[{"id":"a","name":"A"}]}],"attachments":null}}`))
		case strings.HasPrefix(p, "/login/start/web"):
			_, _ = w.Write([]byte(`{"login_id":"P3","type":"cookies","step_id":"fi.mau.fake.cookies","cookies":{"url":"https://example.com/login","wait_for_url_pattern":"^https://example.com/home","fields":[{"id":"sessionid","required":true,"sources":[{"type":"cookie","name":"sessionid","cookie_domain":"example.com"}]}]}}`))
		case strings.HasPrefix(p, "/login/step/P2/"):
			w.WriteHeader(400)
			_, _ = w.Write([]byte(`{"errcode":"FI.MAU.FAKE.PHONE_NUMBER_NOT_PROVIDED","error":"Phone number not provided"}`))
		case strings.HasPrefix(p, "/login/step/"):
			_, _ = w.Write([]byte(`{"login_id":"P1","type":"complete","step_id":"fi.mau.fake.complete","complete":{"user_login_id":"L9"}}`))
		case p == "/contacts":
			_, _ = w.Write([]byte(`{"contacts":[{"id":"c1","name":"Bob","avatar_url":"mxc://s.test/a","identifiers":["tel:+1"],"mxid":"@fake_c1:s.test"}]}`))
		case p == "/search_users":
			w.WriteHeader(501)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED","error":"not supported"}`))
		case strings.HasPrefix(p, "/create_dm/"):
			_, _ = w.Write([]byte(`{"id":"c1","mxid":"@fake_c1:s.test","dm_room_mxid":"!dm:s.test"}`))
		case strings.HasPrefix(p, "/login/cancel/"), strings.HasPrefix(p, "/logout/"):
			_, _ = w.Write([]byte(`{}`))
		default:
			w.WriteHeader(404)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED","error":"Unrecognized endpoint"}`))
		}
	}))
	t.Cleanup(f.srv.Close)
	return f
}

func (f *fakeBridge) client() *Mega {
	return NewMega(Entry{Platform: "fake", URL: f.srv.URL, Secret: secret})
}

func TestStatusConvertsWhoamiAndAcceptsBothTextShapes(t *testing.T) {
	m := newFake(t, false).client()
	st, err := m.Status(context.Background(), alice)
	if err != nil {
		t.Fatal(err)
	}
	if st.NetworkID != "fake" || st.DisplayName != "Fake" || st.CommandPrefix != "!f" || st.Version != "v3" {
		t.Fatalf("%+v", st)
	}
	if len(st.Flows) != 1 || st.Flows[0].Description != "Use your phone" {
		t.Fatalf("an object-shaped text must be reduced to its text: %+v", st.Flows)
	}
	if len(st.Logins) != 1 || st.Logins[0].Name != "Ann" || st.Logins[0].State != "CONNECTED" || st.Logins[0].Phone != "+1555" {
		t.Fatalf("%+v", st.Logins)
	}
}

func TestVersionIsProbedOnceAndFallsBack(t *testing.T) {
	old := newFake(t, false)
	m := old.client()
	if _, err := m.StartLogin(context.Background(), alice, "qr"); err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(old.lastPath, "/v3/login/start/qr") {
		t.Fatalf("an older bridge must be called on v3: %s", old.lastPath)
	}
	before := old.calls.Load()
	_, _ = m.StartLogin(context.Background(), alice, "qr")
	if got := old.calls.Load() - before; got != 1 {
		t.Fatalf("the version must be remembered, not probed again (%d calls)", got)
	}
	newer := newFake(t, true)
	if _, err := newer.client().StartLogin(context.Background(), alice, "qr"); err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(newer.lastPath, "/v4/login/start/qr") {
		t.Fatalf("a newer bridge must be called on v4: %s", newer.lastPath)
	}
}

func TestEveryStepTypeIsConverted(t *testing.T) {
	m := newFake(t, false).client()
	ctx := context.Background()
	qr, err := m.StartLogin(ctx, alice, "qr")
	if err != nil || qr.Type != "display_and_wait" || qr.Display == nil || qr.Display.Kind != "qr" || qr.Display.Data != "2@abc" || !qr.CanCancel || qr.Instructions != "Scan this" || qr.ProcessID != "P1" {
		t.Fatalf("%+v %v", qr, err)
	}
	in, err := m.StartLogin(ctx, alice, "phone")
	if err != nil || in.Type != "user_input" || len(in.Fields) != 1 || in.Fields[0].ID != "fi.mau.fake.phone" || in.Fields[0].Type != "phone_number" || len(in.Fields[0].Options) != 1 {
		t.Fatalf("%+v %v", in, err)
	}
	ck, err := m.StartLogin(ctx, alice, "web")
	if err != nil || ck.Type != "cookies" || ck.Cookies == nil || ck.Cookies.URL != "https://example.com/login" || ck.Cookies.Fields[0].ID != "sessionid" || !ck.Cookies.Fields[0].Required || ck.Cookies.Fields[0].Sources[0].CookieDomain != "example.com" {
		t.Fatalf("%+v %v", ck, err)
	}
	done, err := m.SubmitStep(ctx, alice, "P1", "fi.mau.fake.qr", "display_and_wait", nil)
	if err != nil || done.Type != "complete" || done.LoginID != "L9" {
		t.Fatalf("%+v %v", done, err)
	}
}

func TestSubmitPassesTheAnswerThroughAndErrorsKeepTheirCode(t *testing.T) {
	f := newFake(t, false)
	m := f.client()
	_, err := m.SubmitStep(context.Background(), alice, "P2", "fi.mau.fake.phone", "user_input", json.RawMessage(`{"fi.mau.fake.phone":"+15550100"}`))
	var be *Error
	if !errors.As(err, &be) || be.Code != "FI.MAU.FAKE.PHONE_NUMBER_NOT_PROVIDED" || be.Status != 400 {
		t.Fatalf("a bridge's own error code must reach the person: %v", err)
	}
	if f.lastBody != `{"fi.mau.fake.phone":"+15550100"}` || !strings.HasSuffix(f.lastPath, "/login/step/P2/fi.mau.fake.phone/user_input") {
		t.Fatalf("%s %s", f.lastPath, f.lastBody)
	}
	if _, err := m.SubmitStep(context.Background(), alice, "P2", "s", "teleport", nil); err == nil {
		t.Fatal("an unknown step type must be refused before it reaches the bridge")
	}
}

func TestIdentifiersAreEscapedIntoThePath(t *testing.T) {
	f := newFake(t, false)
	_, err := f.client().CreateDM(context.Background(), alice, "L1", "../logout/L1")
	if err != nil {
		t.Fatal(err)
	}
	// On the wire the identifier is one path segment: its slashes are escaped,
	// so it cannot become a different endpoint.
	const want = "/_matrix/provision/v3/create_dm/..%2Flogout%2FL1"
	if f.lastRaw != want {
		t.Fatalf("a crafted identifier must stay one segment:\n got %s\nwant %s", f.lastRaw, want)
	}
}

func TestContactsSearchAndDM(t *testing.T) {
	m := newFake(t, false).client()
	ctx := context.Background()
	cs, err := m.Contacts(ctx, alice, "")
	if err != nil || len(cs) != 1 || cs[0].Name != "Bob" || cs[0].MXID != "@fake_c1:s.test" || cs[0].Avatar != "mxc://s.test/a" {
		t.Fatalf("%+v %v", cs, err)
	}
	if _, err := m.Search(ctx, alice, "", "bo"); !errors.Is(err, ErrUnsupported) {
		t.Fatalf("a network without search must say so: %v", err)
	}
	dm, err := m.CreateDM(ctx, alice, "L1", "c1")
	if err != nil || dm.DMRoom != "!dm:s.test" {
		t.Fatalf("%+v %v", dm, err)
	}
	if err := m.CancelLogin(ctx, alice, "P1"); err != nil {
		t.Fatal(err)
	}
	if err := m.Logout(ctx, alice, "L1"); err != nil {
		t.Fatal(err)
	}
}

func TestWrongSecretAndWrongUserAreRefusedByTheBridge(t *testing.T) {
	f := newFake(t, false)
	bad := NewMega(Entry{URL: f.srv.URL, Secret: "nope"})
	var be *Error
	if _, err := bad.Status(context.Background(), alice); !errors.As(err, &be) || be.Status != 401 {
		t.Fatalf("%v", err)
	}
	if _, err := f.client().Status(context.Background(), "@other:s.test"); !errors.As(err, &be) || be.Status != 403 {
		t.Fatalf("%v", err)
	}
}

func TestReady(t *testing.T) {
	f := newFake(t, false)
	if err := f.client().Ready(context.Background()); err != nil {
		t.Fatal(err)
	}
	url := f.srv.URL
	f.srv.Close()
	if err := NewMega(Entry{URL: url}).Ready(context.Background()); err == nil {
		t.Fatal("a dead bridge is not ready")
	}
}

// Against a real mautrix bridge started by hand (see docs): set
// ASEMAN_TEST_BRIDGE_URL, ASEMAN_TEST_BRIDGE_SECRET and ASEMAN_TEST_BRIDGE_USER.
func TestRealBridge(t *testing.T) {
	url, sec, user := os.Getenv("ASEMAN_TEST_BRIDGE_URL"), os.Getenv("ASEMAN_TEST_BRIDGE_SECRET"), os.Getenv("ASEMAN_TEST_BRIDGE_USER")
	if url == "" || sec == "" || user == "" {
		t.Skip("set ASEMAN_TEST_BRIDGE_URL, _SECRET and _USER to run against a real bridge")
	}
	m := NewMega(Entry{URL: url, Secret: sec})
	ctx := context.Background()
	if err := m.Ready(ctx); err != nil {
		t.Fatalf("ready: %v", err)
	}
	st, err := m.Status(ctx, user)
	if err != nil || st.NetworkID == "" || len(st.Flows) == 0 {
		t.Fatalf("%+v %v", st, err)
	}
	t.Logf("real bridge: network=%s name=%q api=%s flows=%d", st.NetworkID, st.DisplayName, st.Version, len(st.Flows))
	step, err := m.StartLogin(ctx, user, st.Flows[0].ID)
	if err != nil || step.ProcessID == "" || step.Type == "" {
		t.Fatalf("%+v %v", step, err)
	}
	t.Logf("first step of %q: type=%s id=%s fields=%d", st.Flows[0].ID, step.Type, step.StepID, len(step.Fields))
	if err := m.CancelLogin(ctx, user, step.ProcessID); err != nil {
		t.Logf("cancel: %v", err)
	}
}
