package api

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"github.com/keyhmoham/aseman/gateway/internal/plugins"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"sort"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"testing/fstest"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
	"github.com/keyhmoham/aseman/gateway/internal/hub"
	"github.com/keyhmoham/aseman/gateway/internal/identity"
	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/store"
)

const (
	acctA  = "0000000000000001aaaaaaaaaaaaaaaa"
	acctB  = "0000000000000001bbbbbbbbbbbbbbbb"
	server = "s.test"
	secret = "bridge_secret_0123456789"
)

// stubHomeserver is a homeserver that has no rooms: enough for sessions,
// platforms and logins, which never read a chat.
func stubHomeserver(t *testing.T) *httptest.Server {
	t.Helper()
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		switch {
		case strings.HasSuffix(r.URL.Path, "/register"):
			_, _ = w.Write([]byte(`{"user_id":"x"}`))
		case strings.HasSuffix(r.URL.Path, "/sync"):
			if r.URL.Query().Get("since") != "" {
				time.Sleep(50 * time.Millisecond)
			}
			_, _ = w.Write([]byte(`{"next_batch":"s1","rooms":{}}`))
		default:
			w.WriteHeader(404)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED"}`))
		}
	}))
	t.Cleanup(srv.Close)
	return srv
}

// fakeTelegram is a megabridge with Telegram's flows (including the one the
// gateway hides) and a two-step login.
type fakeTelegram struct {
	srv  *httptest.Server
	mu   sync.Mutex
	seen []string

	// A step that takes as long as a person does: it answers when release is closed.
	release   chan struct{}
	slowCalls atomic.Int32
	slowGone  chan struct{} // closed when a slow call's request is cancelled
	gotCookie atomic.Value  // the body the cookies step was submitted with
}

func newFakeTelegram(t *testing.T) *fakeTelegram {
	f := &fakeTelegram{release: make(chan struct{}), slowGone: make(chan struct{}, 4)}
	f.srv = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		if r.URL.Path == "/_matrix/mau/ready" {
			_, _ = w.Write([]byte(`{}`))
			return
		}
		if r.Header.Get("Authorization") != "Bearer "+secret {
			w.WriteHeader(401)
			_, _ = w.Write([]byte(`{"errcode":"M_UNKNOWN_TOKEN","error":"Invalid auth token"}`))
			return
		}
		b, _ := io.ReadAll(r.Body)
		f.mu.Lock()
		f.seen = append(f.seen, r.Method+" "+r.URL.Path+" "+r.URL.Query().Get("user_id")+" "+string(b))
		f.mu.Unlock()
		p := strings.TrimPrefix(r.URL.Path, "/_matrix/provision")
		if strings.HasPrefix(p, "/v4") {
			w.WriteHeader(404)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED","error":"Unrecognized endpoint"}`))
			return
		}
		p = strings.TrimPrefix(p, "/v3")
		switch {
		case p == "/whoami":
			_, _ = w.Write([]byte(`{"network":{"displayname":"Telegram","network_id":"telegram"},"login_flows":[
			 {"id":"phone","name":"Phone Number"},{"id":"qr","name":"QR Code"},{"id":"manual","name":"Manual","description":"advanced, do not use"},{"id":"slow","name":"Slow"},{"id":"old","name":"Old"},{"id":"cookies","name":"Web page"}],
			 "logins":[{"id":"L1","name":"Ann","state":{"state_event":"CONNECTED"},"profile":{}}]}`))
		case strings.HasPrefix(p, "/login/start/phone"):
			_, _ = w.Write([]byte(`{"login_id":"PROC1","type":"user_input","step_id":"fi.mau.telegram.login.phone_number","user_input":{"fields":[{"type":"phone_number","id":"fi.mau.telegram.login.phone_number","name":"Phone number"}]}}`))
		case strings.HasPrefix(p, "/login/step/PROC1/fi.mau.telegram.login.phone_number/"):
			if strings.Contains(string(b), "bad") {
				w.WriteHeader(400)
				_, _ = w.Write([]byte(`{"errcode":"FI.MAU.TELEGRAM.PHONE_NUMBER_INVALID","error":"That phone number is not valid"}`))
				return
			}
			_, _ = w.Write([]byte(`{"login_id":"PROC1","type":"user_input","step_id":"fi.mau.telegram.login.code","user_input":{"fields":[{"type":"2fa_code","id":"code","name":"Code"}]}}`))
		case strings.HasPrefix(p, "/login/step/PROC1/fi.mau.telegram.login.code/"):
			_, _ = w.Write([]byte(`{"login_id":"PROC1","type":"complete","step_id":"done","complete":{"user_login_id":"L2"}}`))
		case strings.HasPrefix(p, "/login/start/slow"):
			_, _ = w.Write([]byte(`{"login_id":"PROCS","type":"display_and_wait","step_id":"fi.mau.fake.code","display_and_wait":{"type":"code","data":"ABCD-1234"}}`))
		case strings.HasPrefix(p, "/login/step/PROCS/fi.mau.fake.code/display_and_wait"):
			f.slowCalls.Add(1)
			select {
			case <-f.release:
				_, _ = w.Write([]byte(`{"login_id":"PROCS","type":"complete","step_id":"done","complete":{"user_login_id":"L3"}}`))
			case <-r.Context().Done():
				f.slowGone <- struct{}{}
			}
		case strings.HasPrefix(p, "/login/start/cookies"):
			_, _ = w.Write([]byte(`{"login_id":"PROCC","type":"cookies","step_id":"fi.mau.fake.cookies","cookies":{"url":"https://accounts.example/login","fields":[
			 {"id":"SID","required":true,"sources":[{"type":"cookie","name":"SID","cookie_domain":".example"}]},
			 {"id":"HSID","required":true,"sources":[{"type":"cookie","name":"HSID","cookie_domain":".example"}]}]}}`))
		case strings.HasPrefix(p, "/login/step/PROCC/fi.mau.fake.cookies/cookies"):
			f.gotCookie.Store(string(b))
			_, _ = w.Write([]byte(`{"login_id":"PROCC","type":"complete","step_id":"done","complete":{"user_login_id":"L4"}}`))
		case strings.HasPrefix(p, "/login/start/old"):
			_, _ = w.Write([]byte(`{"login_id":"PROCOLD","type":"user_input","step_id":"fi.mau.fake.old","user_input":{"fields":[{"type":"username","id":"u","name":"User"}]}}`))
		case strings.HasPrefix(p, "/login/cancel/PROCOLD"): // an older bridge: no such endpoint
			w.WriteHeader(404)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED","error":"Unrecognized endpoint"}`))
		case strings.HasPrefix(p, "/login/cancel/"):
			_, _ = w.Write([]byte(`{}`))
		case strings.HasPrefix(p, "/logout/"):
			_, _ = w.Write([]byte(`{}`))
		case strings.HasPrefix(p, "/create_dm/"):
			_, _ = w.Write([]byte(`{"id":"42","dm_room_mxid":"!never-appears:s.test"}`))
		default:
			w.WriteHeader(404)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED","error":"Unrecognized endpoint"}`))
		}
	}))
	t.Cleanup(f.srv.Close)
	return f
}

// proofs: "good-<account>" authenticates that account once; anything else is refused.
type fakeVerifier struct {
	mu   sync.Mutex
	used map[string]bool
	down bool
}

func (v *fakeVerifier) Verify(_ context.Context, p identity.Proof) (string, error) {
	if v.down {
		return "", identity.ErrNodeUnreachable
	}
	v.mu.Lock()
	defer v.mu.Unlock()
	if v.used == nil {
		v.used = map[string]bool{}
	}
	acct, ok := strings.CutPrefix(p.Nonce, "good-")
	if !ok || v.used[p.Nonce] {
		return "", identity.ErrInvalidProof
	}
	v.used[p.Nonce] = true
	return acct, nil
}

type rig struct {
	srv *httptest.Server
	api *Server
	tg  *fakeTelegram
	ver *fakeVerifier
}

func newRig(t *testing.T, mut func(*Server)) *rig {
	t.Helper()
	hs := stubHomeserver(t)
	tg := newFakeTelegram(t)
	st := store.NewMemory()
	ctx, cancel := context.WithCancel(context.Background())
	quiet := slog.New(slog.NewTextHandler(io.Discard, nil))
	h := hub.New(ctx, matrix.New(hs.URL, strings.Repeat("a", 32)), server, st, quiet)
	h.SyncTimeout = 200 * time.Millisecond
	// Stop the hub and wait for it before the temporary directory is removed.
	t.Cleanup(func() { cancel(); h.Wait() })
	live, err := platform.Connect([]bridge.Entry{{Platform: "telegram", URL: tg.srv.URL, Secret: secret}})
	if err != nil {
		t.Fatal(err)
	}
	ver := &fakeVerifier{}
	s := New(&Server{DMWait: 200 * time.Millisecond, Sessions: &identity.Sessions{Secret: []byte(strings.Repeat("k", 32)), TTL: time.Hour}, Verifier: ver, Hub: h, Live: live, Log: quiet})
	if mut != nil {
		mut(s)
	}
	srv := httptest.NewServer(s.Handler())
	t.Cleanup(srv.Close)
	return &rig{srv: srv, api: s, tg: tg, ver: ver}
}

// do makes a request; body may be nil, a string or a value to marshal.
func (r *rig) do(t *testing.T, method, path, token string, body any) (int, map[string]any) {
	t.Helper()
	var rd io.Reader
	switch b := body.(type) {
	case nil:
	case string:
		rd = strings.NewReader(b)
	default:
		raw, _ := json.Marshal(b)
		rd = bytes.NewReader(raw)
	}
	req, _ := http.NewRequest(method, r.srv.URL+Prefix+path, rd)
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	var out map[string]any
	raw, _ := io.ReadAll(resp.Body)
	_ = json.Unmarshal(raw, &out)
	return resp.StatusCode, out
}

func (r *rig) login(t *testing.T, acct string) string {
	t.Helper()
	code, out := r.do(t, "POST", "/session", "", map[string]any{"proof": map[string]string{
		"authorization": "Bearer x", "nonce": fmt.Sprintf("good-%s", acct), "timestamp": "1", "signature": "s"}})
	if code != 200 {
		t.Fatalf("session: %d %v", code, out)
	}
	return out["token"].(string)
}

func errCode(out map[string]any) string {
	if e, ok := out["error"].(map[string]any); ok {
		s, _ := e["code"].(string)
		return s
	}
	return ""
}

func TestHealthNeedsNoSessionAndRevealsNoSecrets(t *testing.T) {
	r := newRig(t, nil)
	code, out := r.do(t, "GET", "/health", "", nil)
	if code != 200 || out["status"] != "ok" {
		t.Fatalf("%d %v", code, out)
	}
	raw, _ := json.Marshal(out)
	if strings.Contains(string(raw), secret) {
		t.Fatal("health must not leak the bridge secret")
	}
}

func TestSessionAcceptsAProofOnceAndTheTokenWorks(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	if code, _ := r.do(t, "GET", "/platforms", tok, nil); code != 200 {
		t.Fatalf("the session must be accepted: %d", code)
	}
	// The same proof again is a replay.
	code, out := r.do(t, "POST", "/session", "", map[string]any{"proof": map[string]string{
		"authorization": "Bearer x", "nonce": "good-" + acctA, "timestamp": "1", "signature": "s"}})
	if code != 401 || errCode(out) != "invalid_proof" {
		t.Fatalf("a replayed proof must be refused: %d %v", code, out)
	}
	if code, out := r.do(t, "POST", "/session", "", "{not json"); code != 400 {
		t.Fatalf("%d %v", code, out)
	}
}

func TestSessionReportsAnUnreachableNodeAndHonoursTheAllowList(t *testing.T) {
	r := newRig(t, nil)
	r.ver.down = true
	if code, out := r.do(t, "POST", "/session", "", map[string]any{"proof": map[string]string{"authorization": "a", "nonce": "good-" + acctA, "timestamp": "1", "signature": "s"}}); code != 502 || errCode(out) != "node_unreachable" {
		t.Fatalf("%d %v", code, out)
	}
	only := newRig(t, func(s *Server) { s.Allowed = map[string]bool{acctA: true} })
	only.login(t, acctA)
	if code, out := only.do(t, "POST", "/session", "", map[string]any{"proof": map[string]string{"authorization": "a", "nonce": "good-" + acctB, "timestamp": "1", "signature": "s"}}); code != 403 || errCode(out) != "forbidden" {
		t.Fatalf("an account outside the allow list must not get a session: %d %v", code, out)
	}
}

func TestSessionAttemptsAreRateLimited(t *testing.T) {
	r := newRig(t, nil)
	var last int
	for i := 0; i < 40; i++ {
		last, _ = r.do(t, "POST", "/session", "", map[string]any{"proof": map[string]string{"authorization": "a", "nonce": fmt.Sprintf("bad-%d", i), "timestamp": "1", "signature": "s"}})
	}
	if last != 429 {
		t.Fatalf("hammering sign-in must be limited, last status %d", last)
	}
}

func TestEveryRouteButHealthAndSessionNeedsASession(t *testing.T) {
	r := newRig(t, nil)
	for _, rt := range r.api.routes() {
		if rt.pattern == "GET /health" || rt.pattern == "POST /session" {
			continue
		}
		method, path, _ := strings.Cut(rt.pattern, " ")
		path = strings.NewReplacer("{chat}", "x", "{event}", "e", "{key}", "k", "{token}", "t", "{process}", "p", "{platform}", "telegram", "{login}", "l", "{id}", "telegram").Replace(path)
		code, out := r.do(t, method, path, "", nil)
		if code != 401 {
			t.Errorf("%s answered %d without a session: %v", rt.pattern, code, out)
		}
		if code, _ := r.do(t, method, path, "forged.token", nil); code != 401 {
			t.Errorf("%s accepted a forged token (%d)", rt.pattern, code)
		}
	}
}

func TestTheQueryTokenWorksOnMediaOnly(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	if code, _ := r.do(t, "GET", "/chats?token="+tok, "", nil); code != 401 {
		t.Fatalf("a token in the URL must not authenticate ordinary calls: %d", code)
	}
	// Media with the token in the query gets past authentication (the token inside is junk → 404, not 401).
	if code, _ := r.do(t, "GET", "/media/junk?token="+tok, "", nil); code == 401 {
		t.Fatal("media must accept the session in the query")
	}
}

// The ways to write into a chat are exactly these. If this fails you added a
// route that can reach a remote network: make sure agent work cannot use it,
// then update ChatWriters and this list on purpose.
func TestTheOnlyWaysToWriteToAChatArePinned(t *testing.T) {
	want := []string{
		"DELETE /chats/{chat}/messages/{event}",
		"DELETE /chats/{chat}/messages/{event}/reactions/{key}",
		"POST /chats/{chat}/media",
		"POST /chats/{chat}/messages",
		"POST /chats/{chat}/polls",
		"PUT /chats/{chat}/messages/{event}/reactions/{key}",
		"PUT /chats/{chat}/polls/{event}/vote",
	}
	got := append([]string(nil), ChatWriters...)
	sort.Strings(got)
	if strings.Join(got, "|") != strings.Join(want, "|") {
		t.Fatalf("ChatWriters changed:\n got %v\nwant %v", got, want)
	}
	r := newRig(t, nil)
	have := map[string]bool{}
	for _, rt := range r.api.routes() {
		have[rt.pattern] = true
	}
	for _, w := range ChatWriters {
		if !have[w] {
			t.Errorf("%s is listed as a chat writer but is not a route", w)
		}
	}
	// No route's name suggests agent work: nothing here runs agents.
	for pat := range have {
		for _, bad := range []string{"agent-run", "agent/", "/ask", "/run", "/draft"} {
			if strings.Contains(pat, bad) {
				t.Errorf("%s: the gateway must not host agent work", pat)
			}
		}
	}
}

func TestPlatformsListsEverythingAndOnlyOffersWhatCanBeUsed(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	code, out := r.do(t, "GET", "/platforms", tok, nil)
	if code != 200 {
		t.Fatalf("%d %v", code, out)
	}
	byID := map[string]map[string]any{}
	for _, p := range out["platforms"].([]any) {
		m := p.(map[string]any)
		byID[m["id"].(string)] = m
	}
	if len(byID) != len(platform.All()) {
		t.Fatalf("%d platforms listed, %d known", len(byID), len(platform.All()))
	}
	tg := byID["telegram"]
	if tg["state"] != "up" {
		t.Fatalf("%v", tg)
	}
	flows := tg["flows"].([]any)
	for _, f := range flows {
		if f.(map[string]any)["id"] == "manual" {
			t.Fatalf("Telegram's 'manual, do not use' flow must be hidden: %v", flows)
		}
	}
	if len(flows) != 5 { // phone, qr and the three test flows
		t.Fatalf("flows: %v", flows)
	}
	if logins := tg["logins"].([]any); len(logins) != 1 || logins[0].(map[string]any)["name"] != "Ann" {
		t.Fatalf("%v", tg["logins"])
	}
	if byID["whatsapp"]["state"] != "disabled" || byID["imessage"]["state"] != "unsupported" || byID["imessage"]["reason"] == "" {
		t.Fatalf("whatsapp=%v imessage=%v", byID["whatsapp"], byID["imessage"])
	}
	if raw, _ := json.Marshal(out); strings.Contains(string(raw), secret) || strings.Contains(string(raw), r.tg.srv.URL) {
		t.Fatal("the answer must not reveal the bridge's secret or address")
	}
	// Each call asks the bridge about THIS person, never another.
	r.tg.mu.Lock()
	defer r.tg.mu.Unlock()
	for _, s := range r.tg.seen {
		if !strings.Contains(s, identity.MXID(acctA, server)) {
			t.Fatalf("the bridge was asked about someone else: %s", s)
		}
	}
}

func TestLoginWalksThroughStepsAndBridgeErrorsKeepTheirCode(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)

	code, out := r.do(t, "POST", "/logins/start", tok, map[string]string{"platform": "telegram", "flow": "phone"})
	if code != 200 {
		t.Fatalf("%d %v", code, out)
	}
	step := out["step"].(map[string]any)
	proc := step["process_id"].(string)
	if proc != "telegram.PROC1" || step["type"] != "user_input" {
		t.Fatalf("a process id must say which network it belongs to: %v", step)
	}

	// A wrong answer: the bridge's own error code reaches the person, and the login is over.
	code, out = r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "fi.mau.telegram.login.phone_number", "type": "user_input", "data": map[string]string{"fi.mau.telegram.login.phone_number": "bad"}})
	if code != 400 || errCode(out) != "FI.MAU.TELEGRAM.PHONE_NUMBER_INVALID" {
		t.Fatalf("%d %v", code, out)
	}
	if e := out["error"].(map[string]any); e["source"] != "bridge" || e["message"] != "That phone number is not valid" {
		t.Fatalf("%v", e)
	}
	if code, _ = r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "x", "type": "user_input"}); code != 404 {
		t.Fatalf("a failed login must not be continued: %d", code)
	}

	// A good run through to completion.
	_, out = r.do(t, "POST", "/logins/start", tok, map[string]string{"platform": "telegram", "flow": "phone"})
	proc = out["step"].(map[string]any)["process_id"].(string)
	code, out = r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "fi.mau.telegram.login.phone_number", "type": "user_input", "data": map[string]string{"fi.mau.telegram.login.phone_number": "+15550100"}})
	if code != 200 || out["step"].(map[string]any)["step_id"] != "fi.mau.telegram.login.code" {
		t.Fatalf("%d %v", code, out)
	}
	code, out = r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "fi.mau.telegram.login.code", "type": "user_input", "data": map[string]string{"code": "12345"}})
	done := out["step"].(map[string]any)
	if code != 200 || done["type"] != "complete" || done["login_id"] != "L2" {
		t.Fatalf("%d %v", code, out)
	}
	if code, _ = r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "x", "type": "user_input"}); code != 404 {
		t.Fatalf("a finished login is over: %d", code)
	}
}

func TestOneBodyCannotDriveAnotherPersonsLogin(t *testing.T) {
	r := newRig(t, nil)
	a, b := r.login(t, acctA), r.login(t, acctB)
	_, out := r.do(t, "POST", "/logins/start", a, map[string]string{"platform": "telegram", "flow": "phone"})
	proc := out["step"].(map[string]any)["process_id"].(string)
	before := len(r.tg.seen)
	for _, path := range []string{"/logins/" + proc + "/step", "/logins/" + proc + "/cancel"} {
		r.do(t, "POST", path, b, map[string]any{"step_id": "fi.mau.telegram.login.phone_number", "type": "user_input"})
	}
	r.tg.mu.Lock()
	defer r.tg.mu.Unlock()
	for _, s := range r.tg.seen[before:] {
		if strings.Contains(s, "/login/") {
			t.Fatalf("B's request must never reach the bridge for A's login: %s", s)
		}
	}
	if code, _ := r.do(t, "POST", "/logins/"+proc+"/step", b, map[string]any{"step_id": "s", "type": "user_input"}); code != 404 {
		t.Fatalf("got %d", code)
	}
}

func TestLoginRefusesWhatIsNotOffered(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	cases := map[string]map[string]string{
		"unknown platform":  {"platform": "myspace", "flow": "x"},
		"disabled platform": {"platform": "whatsapp", "flow": "qr"},
		"no flow":           {"platform": "telegram"},
		"the hidden flow":   {"platform": "telegram", "flow": "manual"},
	}
	for name, body := range cases {
		if code, out := r.do(t, "POST", "/logins/start", tok, body); code < 400 || code >= 500 {
			t.Errorf("%s: %d %v", name, code, out)
		}
	}
}

func TestABridgeThatRefusesTheGatewayIsReportedAsAFaultNotAsTheirs(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	live, _ := platform.Connect([]bridge.Entry{{Platform: "telegram", URL: r.tg.srv.URL, Secret: "wrong_secret_wrong_secret"}})
	r.api.Live = live
	code, out := r.do(t, "POST", "/logins/start", tok, map[string]string{"platform": "telegram", "flow": "phone"})
	if code != 502 || errCode(out) != "bridge_misconfigured" {
		t.Fatalf("a bad secret is the operator's problem, not a 401 for the person: %d %v", code, out)
	}
}

func TestChatStartUsesThePlatformAdapter(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	for _, bad := range []string{"", "ab", "bad__name"} {
		if code, out := r.do(t, "POST", "/chats/dm", tok, map[string]string{"platform": "telegram", "login": "L1", "identifier": bad}); code != 400 {
			t.Errorf("%q: %d %v", bad, code, out)
		}
	}
	// A well-formed handle reaches the bridge in the form the bridge resolves.
	code, out := r.do(t, "POST", "/chats/dm", tok, map[string]string{"platform": "telegram", "login": "L1", "identifier": "@durov"})
	if code != http.StatusAccepted || out["pending"] != true {
		t.Fatalf("the bridge made a chat the person has not been shown yet: %d %v", code, out)
	}
	r.tg.mu.Lock()
	defer r.tg.mu.Unlock()
	if last := r.tg.seen[len(r.tg.seen)-1]; !strings.Contains(last, "/create_dm/durov") {
		t.Fatalf("the @ must be dropped: %s", last)
	}
	if code, _ := r.do(t, "POST", "/chats/dm", tok, map[string]string{"platform": "discord", "identifier": "x"}); code != 409 && code != 400 {
		t.Fatalf("%d", code)
	}
}

func TestMediaFromRemoteContactsIsNeverShownInPlace(t *testing.T) {
	for ct, want := range map[string]bool{
		"image/png": true, "image/jpeg; charset=x": true, "audio/ogg": true, "video/mp4": true,
		"image/svg+xml": false, "text/html": false, "application/pdf": false, "application/javascript": false, "": false,
	} {
		if got := inlineSafe(ct); got != want {
			t.Errorf("%q inline=%v want %v", ct, got, want)
		}
	}
}

func TestSafeNameKeepsUploadsToAPlainName(t *testing.T) {
	for in, want := range map[string]string{
		"photo.png": "photo.png", "../../etc/passwd": "passwd", `C:\x\y.txt`: "y.txt", "": "file", "..": "file", "a\x00b.txt": "ab.txt",
	} {
		if got := safeName(in); got != want {
			t.Errorf("%q -> %q want %q", in, got, want)
		}
	}
	if len(safeName(strings.Repeat("a", 500))) > 120 {
		t.Error("names are bounded")
	}
}

func TestErrorsAreNeverTheRawInternalError(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	// A chat id that is not a chat: a clean 404, no stack, no homeserver text.
	code, out := r.do(t, "GET", "/chats/not-a-chat", tok, nil)
	if code != 404 || errCode(out) != "no_such_chat" {
		t.Fatalf("%d %v", code, out)
	}
	raw, _ := json.Marshal(out)
	if strings.Contains(string(raw), "matrix") || strings.Contains(string(raw), "panic") {
		t.Fatalf("%s", raw)
	}
}

// ---- login steps that take a person's time, and web-page steps ---------------

func (r *rig) startFlow(t *testing.T, tok, flow string) string {
	t.Helper()
	code, out := r.do(t, "POST", "/logins/start", tok, map[string]string{"platform": "telegram", "flow": flow})
	if code != 200 {
		t.Fatalf("start %s: %d %v", flow, code, out)
	}
	return out["step"].(map[string]any)["process_id"].(string)
}

func waitFor(t *testing.T, what string, cond func() bool) {
	t.Helper()
	for i := 0; i < 200; i++ {
		if cond() {
			return
		}
		time.Sleep(10 * time.Millisecond)
	}
	t.Fatalf("timed out waiting for %s", what)
}

// A step that is not done within the wait is answered "pending" and asked again;
// the bridge is called once, however many times it is asked.
func TestALongStepIsAnsweredPendingAndJoinedNotRepeated(t *testing.T) {
	r := newRig(t, func(s *Server) { s.StepWait = 80 * time.Millisecond })
	tok := r.login(t, acctA)
	proc := r.startFlow(t, tok, "slow")
	body := map[string]any{"step_id": "fi.mau.fake.code", "type": "display_and_wait"}

	for i := 0; i < 3; i++ {
		code, out := r.do(t, "POST", "/logins/"+proc+"/step", tok, body)
		if code != 202 || out["pending"] != true {
			t.Fatalf("ask %d: %d %v", i, code, out)
		}
	}
	close(r.tg.release)
	code, out := r.do(t, "POST", "/logins/"+proc+"/step", tok, body)
	if code != 200 || out["step"].(map[string]any)["type"] != "complete" {
		t.Fatalf("%d %v", code, out)
	}
	if n := r.tg.slowCalls.Load(); n != 1 {
		t.Fatalf("the bridge was called %d times for one step", n)
	}
}

// The request that asked may end (a proxy's timeout, a phone's browser in the
// background): the step goes on, and the person gets its answer when they ask again.
func TestAClientThatGoesAwayDoesNotEndTheStep(t *testing.T) {
	r := newRig(t, func(s *Server) { s.StepWait = 5 * time.Second })
	tok := r.login(t, acctA)
	proc := r.startFlow(t, tok, "slow")

	ctx, cancel := context.WithCancel(context.Background())
	req, _ := http.NewRequestWithContext(ctx, "POST", r.srv.URL+Prefix+"/logins/"+proc+"/step", strings.NewReader(`{"step_id":"fi.mau.fake.code","type":"display_and_wait"}`))
	req.Header.Set("Authorization", "Bearer "+tok)
	done := make(chan struct{})
	go func() { _, _ = http.DefaultClient.Do(req); close(done) }()
	waitFor(t, "the bridge to be asked", func() bool { return r.tg.slowCalls.Load() == 1 })
	cancel() // the browser went away
	<-done
	select {
	case <-r.tg.slowGone:
		t.Fatal("the bridge's call was cancelled with the browser's request")
	case <-time.After(150 * time.Millisecond):
	}

	close(r.tg.release) // the code was entered on the phone
	code, out := r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "fi.mau.fake.code", "type": "display_and_wait"})
	if code != 200 || out["step"].(map[string]any)["type"] != "complete" {
		t.Fatalf("%d %v", code, out)
	}
	if n := r.tg.slowCalls.Load(); n != 1 {
		t.Fatalf("the step was asked of the bridge %d times", n)
	}
}

func TestCancellingALoginStopsTheStepThatIsWaiting(t *testing.T) {
	r := newRig(t, func(s *Server) { s.StepWait = 60 * time.Millisecond })
	tok := r.login(t, acctA)
	proc := r.startFlow(t, tok, "slow")
	if code, _ := r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "fi.mau.fake.code", "type": "display_and_wait"}); code != 202 {
		t.Fatalf("%d", code)
	}
	if code, _ := r.do(t, "POST", "/logins/"+proc+"/cancel", tok, nil); code != 200 {
		t.Fatalf("%d", code)
	}
	select {
	case <-r.tg.slowGone:
	case <-time.After(2 * time.Second):
		t.Fatal("the bridge was still waiting after the login was cancelled")
	}
}

func TestPastedCookiesAreReadByTheGatewayAndAWrongPasteKeepsTheLoginAlive(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	proc := r.startFlow(t, tok, "cookies")
	step := func(paste string) (int, map[string]any) {
		return r.do(t, "POST", "/logins/"+proc+"/step", tok, map[string]any{"step_id": "fi.mau.fake.cookies", "type": "cookies", "paste": paste})
	}

	for _, bad := range []string{"hello", `{"SID":"only-one"}`, "curl 'https://x.example' -H 'cookie: SID=a'"} {
		code, out := step(bad)
		if code != 400 || errCode(out) != "bad_input" {
			t.Fatalf("%q: %d %v", bad, code, out)
		}
	}
	if r.tg.gotCookie.Load() != nil {
		t.Fatalf("a wrong paste reached the bridge: %v", r.tg.gotCookie.Load())
	}
	code, out := step("curl 'https://x.example/web/config' -H 'cookie: SID=s%2F1; HSID=h; OTHER=ignored'")
	if code != 200 || out["step"].(map[string]any)["type"] != "complete" {
		t.Fatalf("the login must still be going after wrong pastes: %d %v", code, out)
	}
	var sent map[string]string
	if err := json.Unmarshal([]byte(r.tg.gotCookie.Load().(string)), &sent); err != nil || sent["SID"] != "s/1" || sent["HSID"] != "h" || len(sent) != 2 {
		t.Fatalf("what the bridge got: %v (%v)", r.tg.gotCookie.Load(), err)
	}
}

func TestCancellingOnABridgeWithoutACancelEndpointIsDoneNotAnError(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	proc := r.startFlow(t, tok, "old")
	if code, out := r.do(t, "POST", "/logins/"+proc+"/cancel", tok, nil); code != 200 {
		t.Fatalf("%d %v", code, out)
	}
}

func TestOnlyAnAuthenticationRefusalIsASetupFault(t *testing.T) {
	for code, want := range map[string]bool{"M_UNKNOWN_TOKEN": true, "M_MISSING_TOKEN": true, "M_FORBIDDEN": true,
		"FI.MAU.BRIDGE.TOO_MANY_LOGINS": false, "FI.MAU.DISCORD.POST_LOGIN_CONNECTION_FAILED": false, "": false} {
		if isCredentialFault(code) != want {
			t.Errorf("%q: want %v", code, want)
		}
	}
}

func TestPluginsAreListedWithAHashAndServedByIt(t *testing.T) {
	fs := fstest.MapFS{
		"pp/manifest.json": {Data: []byte(`{"id":"pp","name":"P","version":"1","networks":["whatsapp"],"runtime":"quickjs","entry":"main.js","hooks":["renderMessage"],"capabilities":["messenger.render"]}`)},
		"pp/main.js":       {Data: []byte("function renderMessage(){return 'null'}")},
	}
	reg, err := plugins.Load(fs)
	if err != nil {
		t.Fatal(err)
	}
	r := newRig(t, func(s *Server) { s.Plugins = reg })
	tok := r.login(t, acctA)

	code, out := r.do(t, "GET", "/plugins", tok, nil)
	list, _ := out["plugins"].([]any)
	if code != 200 || len(list) != 1 {
		t.Fatalf("%d %v", code, out)
	}
	hash := list[0].(map[string]any)["hash"].(string)
	if hash == "" || list[0].(map[string]any)["id"] != "pp" {
		t.Fatalf("%v", list[0])
	}

	req, _ := http.NewRequest("GET", r.srv.URL+Prefix+"/plugins/pp/main.js", nil)
	req.Header.Set("Authorization", "Bearer "+tok)
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	body, _ := io.ReadAll(resp.Body)
	resp.Body.Close()
	if resp.StatusCode != 200 || !strings.Contains(string(body), "renderMessage") || resp.Header.Get("ETag") != `"`+hash+`"` || !strings.Contains(resp.Header.Get("Content-Type"), "javascript") {
		t.Fatalf("%d %q %v", resp.StatusCode, body, resp.Header)
	}
	// Asking again with the hash it has costs nothing.
	req.Header.Set("If-None-Match", `"`+hash+`"`)
	resp, _ = http.DefaultClient.Do(req)
	resp.Body.Close()
	if resp.StatusCode != http.StatusNotModified {
		t.Fatalf("%d", resp.StatusCode)
	}
	if code, _ := r.do(t, "GET", "/plugins/none/main.js", tok, nil); code != 404 {
		t.Fatalf("%d", code)
	}
	if code, _ := r.do(t, "GET", "/plugins", "", nil); code != 401 {
		t.Fatalf("plugins are for signed-in people: %d", code)
	}
}

// Connecting a messenger asks for its chat list to be read: the answer says how many chats the person has
// there and whether more are coming, and it never touches another network or another person.
func TestSyncingANetworkReportsItsChatsAndRefusesWhatIsNotRunning(t *testing.T) {
	r := newRig(t, nil)
	tok := r.login(t, acctA)
	code, out := r.do(t, "POST", "/platforms/telegram/sync", tok, nil)
	if code != 200 {
		t.Fatalf("%d %v", code, out)
	}
	if out["platform"] != "telegram" || out["chats"] != float64(0) || out["syncing"] != false {
		t.Fatalf("a connected network with no chat yet: %v", out)
	}
	if logins, _ := out["logins"].([]any); len(logins) != 1 {
		t.Fatalf("the person's accounts on the network are reported: %v", out)
	}
	if code, out := r.do(t, "POST", "/platforms/whatsapp/sync", tok, nil); code != 409 || errCode(out) != "platform_disabled" {
		t.Fatalf("a network that is not running: %d %v", code, out)
	}
	if code, out := r.do(t, "POST", "/platforms/nonesuch/sync", tok, nil); code != 404 {
		t.Fatalf("an unknown network: %d %v", code, out)
	}
	r.tg.mu.Lock()
	defer r.tg.mu.Unlock()
	for _, s := range r.tg.seen {
		if !strings.Contains(s, identity.MXID(acctA, server)) {
			t.Fatalf("the bridge was asked about someone else: %s", s)
		}
	}
}
