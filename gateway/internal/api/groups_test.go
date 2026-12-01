package api

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"net/url"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
	"github.com/keyhmoham/aseman/gateway/internal/hub"
	"github.com/keyhmoham/aseman/gateway/internal/identity"
	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/store"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// A homeserver with one bridged group in it, and a bridge that answers the way a real one does: it
// says SUCCESS or FAIL for an event a person sent as a com.beeper.message_send_status event in the
// room (the shape is taken from mautrix's bridgev2 ToMSSEvent).
type groupHS struct {
	t      *testing.T
	srv    *httptest.Server
	mu     sync.Mutex
	proto  string
	me     string
	bot    string
	rooms  map[string]*grpRoom
	order  []string
	puts   []string // "type/key {content}" of every state write, in order
	status func(typ, key string, content map[string]any) string
	seq    int
	next   int
}

type grpRoom struct {
	state   map[string]map[string]any // type|key -> content
	pending []map[string]any          // events for the next sync
	sent    bool
}

func newGroupHS(t *testing.T, proto string) *groupHS {
	h := &groupHS{t: t, proto: proto, me: identity.MXID(acctA, server), bot: "@" + proto + "bot:" + server, rooms: map[string]*grpRoom{}}
	h.status = func(string, string, map[string]any) string { return "ok" }
	h.srv = httptest.NewServer(http.HandlerFunc(h.serve))
	t.Cleanup(h.srv.Close)
	return h
}

// roomMadeAt is when the fake homeserver says its rooms were made.
const roomMadeAt = 1700000000000

func member(ms, name string) map[string]any {
	return map[string]any{"membership": ms, "displayname": name}
}

// addGroup puts a bridged group in the homeserver. myLevel is the person's power level.
func (h *groupHS) addGroup(id string, myLevel int, openInfo bool) {
	h.mu.Lock()
	defer h.mu.Unlock()
	ghost := func(n int) string { return fmt.Sprintf("@%s_%d:%s", h.proto, n, server) }
	pl := map[string]any{"users": map[string]any{h.me: myLevel, ghost(2): 50, h.bot: 100}, "kick": 50, "invite": 50, "state_default": 50}
	if openInfo {
		pl["events"] = map[string]any{"m.room.name": 0, "m.room.topic": 0, "m.room.avatar": 0}
	}
	h.rooms[id] = &grpRoom{state: map[string]map[string]any{
		"m.bridge|k":                {"bridgebot": h.bot, "protocol": map[string]any{"id": h.proto, "displayname": h.proto}, "channel": map[string]any{"id": "42", "fi.mau.receiver": "L1"}},
		"m.room.create|":            {"creator": h.bot},
		"m.room.name|":              {"name": "Team"},
		"m.room.topic|":             {"topic": "old topic"},
		"m.room.power_levels|":      pl,
		"m.room.member|" + h.me:     member("join", "Me"),
		"m.room.member|" + ghost(1): member("join", "Ann"),
		"m.room.member|" + ghost(2): member("join", "Bob"),
		"m.room.member|" + ghost(3): member("invite", "Cleo"),
		"m.room.member|" + h.bot:    member("join", "Bridge"),
	}}
	h.order = append(h.order, id)
}

func (h *groupHS) ghost(n int) string { return fmt.Sprintf("@%s_%d:%s", h.proto, n, server) }

func (h *groupHS) putsList() []string {
	h.mu.Lock()
	defer h.mu.Unlock()
	return append([]string(nil), h.puts...)
}

func (h *groupHS) stateEvents(r *grpRoom) []map[string]any {
	var out []map[string]any
	keys := make([]string, 0, len(r.state))
	for k := range r.state {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	for _, k := range keys {
		typ, key, _ := strings.Cut(k, "|")
		sender := h.bot
		ts := int64(1)
		if typ == "m.room.create" {
			ts = roomMadeAt
		}
		out = append(out, map[string]any{"type": typ, "state_key": key, "content": r.state[k], "sender": sender, "event_id": "$s" + k, "origin_server_ts": ts})
	}
	return out
}

func (h *groupHS) serve(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	h.mu.Lock()
	defer h.mu.Unlock()
	p := r.URL.Path
	reply := func(v any) { _ = json.NewEncoder(w).Encode(v) }
	forbid := func() {
		w.WriteHeader(403)
		reply(map[string]any{"errcode": "M_FORBIDDEN", "error": "You don't have permission"})
	}
	switch {
	case strings.HasSuffix(p, "/register"):
		reply(map[string]any{"user_id": "x"})
	case strings.HasSuffix(p, "/sync"):
		since := r.URL.Query().Get("since")
		join := map[string]any{}
		for id, rm := range h.rooms {
			if since == "" || !rm.sent {
				rm.sent = true
				join[id] = map[string]any{"state": map[string]any{"events": h.stateEvents(rm)}, "timeline": map[string]any{"events": rm.pending}}
				rm.pending = nil
			} else if len(rm.pending) > 0 {
				join[id] = map[string]any{"timeline": map[string]any{"events": rm.pending}}
				rm.pending = nil
			}
		}
		h.next++
		if len(join) == 0 && since != "" {
			h.mu.Unlock()
			time.Sleep(30 * time.Millisecond)
			h.mu.Lock()
		}
		reply(map[string]any{"next_batch": fmt.Sprintf("s%d", h.next), "rooms": map[string]any{"join": join}})
	case strings.Contains(p, "/upload"):
		b, _ := io.ReadAll(r.Body)
		reply(map[string]any{"content_uri": fmt.Sprintf("mxc://%s/pic%d", server, len(b))})
	case strings.Contains(p, "/rooms/"):
		h.room(w, r, reply, forbid)
	default:
		w.WriteHeader(404)
		reply(map[string]any{"errcode": "M_UNRECOGNIZED"})
	}
}

func (h *groupHS) room(w http.ResponseWriter, r *http.Request, reply func(any), forbid func()) {
	rest := strings.SplitN(r.URL.EscapedPath(), "/rooms/", 2)[1]
	parts := strings.Split(rest, "/")
	roomID, _ := url.PathUnescape(parts[0])
	rm := h.rooms[roomID]
	if rm == nil {
		w.WriteHeader(404)
		reply(map[string]any{"errcode": "M_NOT_FOUND"})
		return
	}
	pl := unified.ParsePowerLevels(mustJSON(rm.state["m.room.power_levels|"]))
	switch {
	case len(parts) >= 2 && parts[1] == "members":
		want := r.URL.Query().Get("membership")
		var chunk []map[string]any
		for k, c := range rm.state {
			typ, key, _ := strings.Cut(k, "|")
			if typ == "m.room.member" && (want == "" || c["membership"] == want) {
				chunk = append(chunk, map[string]any{"type": typ, "state_key": key, "content": c})
			}
		}
		reply(map[string]any{"chunk": chunk})
	case len(parts) >= 3 && parts[1] == "state" && r.Method == http.MethodGet:
		typ, _ := url.PathUnescape(parts[2])
		key := ""
		if len(parts) > 3 {
			key, _ = url.PathUnescape(parts[3])
		}
		c, ok := rm.state[typ+"|"+key]
		if !ok {
			w.WriteHeader(404)
			reply(map[string]any{"errcode": "M_NOT_FOUND"})
			return
		}
		reply(c)
	case len(parts) >= 3 && parts[1] == "state" && r.Method == http.MethodPut:
		typ, _ := url.PathUnescape(parts[2])
		key := ""
		if len(parts) > 3 {
			key, _ = url.PathUnescape(parts[3])
		}
		var content map[string]any
		_ = json.NewDecoder(r.Body).Decode(&content)
		me := h.me
		// What a homeserver checks: the sender's power level against the room's.
		switch typ {
		case "m.room.member":
			switch content["membership"] {
			case "invite":
				if pl.Level(me) < pl.Invite {
					forbid()
					return
				}
			case "leave":
				if key != me && !(pl.Level(me) >= pl.Kick && pl.Level(me) > pl.Level(key)) {
					forbid()
					return
				}
			}
		default:
			if !pl.CanSetState(me, typ) {
				forbid()
				return
			}
		}
		raw, _ := json.Marshal(content)
		h.puts = append(h.puts, typ+"/"+key+" "+string(raw))
		h.seq++
		id := fmt.Sprintf("$ev%d", h.seq)
		verdict := h.status(typ, key, content)
		if verdict != "silent" {
			st := map[string]any{"m.relates_to": map[string]any{"rel_type": "m.reference", "event_id": id}, "network": h.proto}
			if msg, failed := strings.CutPrefix(verdict, "fail:"); failed {
				st["status"], st["message"] = "FAIL_PERMANENT", msg
			} else {
				st["status"] = "SUCCESS"
			}
			rm.pending = append(rm.pending, map[string]any{"type": "com.beeper.message_send_status", "sender": h.bot, "event_id": id + "s", "origin_server_ts": 2, "content": st})
		}
		if !strings.HasPrefix(verdict, "fail:") && verdict != "silent" {
			rm.state[typ+"|"+key] = content
		}
		reply(map[string]any{"event_id": id})
	default:
		w.WriteHeader(404)
		reply(map[string]any{"errcode": "M_UNRECOGNIZED"})
	}
}

func mustJSON(v any) []byte { b, _ := json.Marshal(v); return b }

// A bridge that can create groups.
type groupBridge struct {
	srv  *httptest.Server
	mu   sync.Mutex
	seen []string
	hs   *groupHS
}

func newGroupBridge(t *testing.T, hs *groupHS) *groupBridge {
	b := &groupBridge{hs: hs}
	b.srv = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		if r.URL.Path == "/_matrix/mau/ready" {
			_, _ = w.Write([]byte(`{}`))
			return
		}
		body, _ := io.ReadAll(r.Body)
		b.mu.Lock()
		b.seen = append(b.seen, r.Method+" "+strings.TrimPrefix(r.URL.Path, "/_matrix/provision")+"?"+r.URL.RawQuery+" "+string(body))
		b.mu.Unlock()
		switch p := strings.TrimPrefix(r.URL.Path, "/_matrix/provision/v3"); {
		case p == "/capabilities":
			_, _ = w.Write([]byte(`{"resolve_identifier":{"create_dm":true},"group_creation":{"group":{"type_description":"a group chat","name":{"allowed":true,"required":true,"max_length":100},
			 "participants":{"allowed":true,"required":true,"min_length":1},"disappear":{"allowed":true,"settings":{"types":["after_send"],"timers":[86400000,604800000]}}}}}`))
		case strings.HasPrefix(p, "/create_group/"):
			var in map[string]any
			_ = json.Unmarshal(body, &in)
			if n, _ := in["name"].(map[string]any); n == nil {
				w.WriteHeader(400)
				_, _ = w.Write([]byte(`{"errcode":"M_INVALID_PARAM","error":"Name is required"}`))
				return
			}
			hs.addGroup("!new:"+server, 50, false)
			_, _ = w.Write([]byte(`{"id":"42","mxid":"!new:` + server + `","failed_participants":{"15559998888":{"reason":"They only let contacts add them"}}}`))
		case strings.HasPrefix(p, "/resolve_identifier/"):
			if strings.Contains(p, "unknown") {
				w.WriteHeader(404)
				_, _ = w.Write([]byte(`{"errcode":"M_NOT_FOUND","error":"Identifier not found"}`))
				return
			}
			_, _ = w.Write([]byte(`{"id":"15551230000","name":"Dee","identifiers":["tel:+15551230000"],"mxid":"@` + hs.proto + `_15551230000:` + server + `"}`))
		default:
			w.WriteHeader(404)
			_, _ = w.Write([]byte(`{"errcode":"M_UNRECOGNIZED"}`))
		}
	}))
	t.Cleanup(b.srv.Close)
	return b
}

func (b *groupBridge) calls() []string {
	b.mu.Lock()
	defer b.mu.Unlock()
	return append([]string(nil), b.seen...)
}

type groupRig struct {
	*rig
	hs  *groupHS
	br  *groupBridge
	tok string
}

func newGroupRig(t *testing.T, proto string) *groupRig {
	t.Helper()
	hs := newGroupHS(t, proto)
	br := newGroupBridge(t, hs)
	st, _ := store.Open(filepath.Join(t.TempDir(), "s.json"))
	ctx, cancel := context.WithCancel(context.Background())
	quiet := slog.New(slog.NewTextHandler(io.Discard, nil))
	h := hub.New(ctx, matrix.New(hs.srv.URL, strings.Repeat("a", 32)), server, st, quiet)
	h.SyncTimeout = 200 * time.Millisecond
	h.StatusWait = 400 * time.Millisecond
	t.Cleanup(func() { cancel(); h.Wait() })
	live, err := platform.Connect([]bridge.Entry{{Platform: proto, URL: br.srv.URL, Secret: secret}})
	if err != nil {
		t.Fatal(err)
	}
	s := New(&Server{DMWait: 600 * time.Millisecond, Sessions: &identity.Sessions{Secret: []byte(strings.Repeat("k", 32)), TTL: time.Hour}, Verifier: &fakeVerifier{}, Hub: h, Live: live, Log: quiet})
	srv := httptest.NewServer(s.Handler())
	t.Cleanup(srv.Close)
	g := &groupRig{rig: &rig{srv: srv, api: s, ver: &fakeVerifier{}}, hs: hs, br: br}
	g.tok = g.login(t, acctA)
	return g
}

func chatOf(room string) string { return unified.ChatID(room) }

func (g *groupRig) waitChat(t *testing.T, room string) {
	t.Helper()
	deadline := time.Now().Add(5 * time.Second)
	for time.Now().Before(deadline) {
		if code, _ := g.do(t, "GET", "/chats/"+chatOf(room), g.tok, nil); code == 200 {
			return
		}
		time.Sleep(50 * time.Millisecond)
	}
	t.Fatalf("the chat %s never appeared", room)
}

func (g *groupRig) rawDo(t *testing.T, method, path, ctype string, body []byte) (int, map[string]any) {
	t.Helper()
	req, _ := http.NewRequest(method, g.srv.URL+Prefix+path, bytes.NewReader(body))
	req.Header.Set("Authorization", "Bearer "+g.tok)
	if ctype != "" {
		req.Header.Set("Content-Type", ctype)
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

// ── tests ────────────────────────────────────────────────────────────────────

func TestGroupWritersArePinnedAndNeverAgentRoutes(t *testing.T) {
	want := []string{
		"DELETE /chats/{chat}/members/{user}", "PATCH /chats/{chat}/group", "POST /chats/{chat}/leave", "POST /chats/{chat}/members",
		"POST /groups", "POST /uploads/avatar", "PUT /chats/{chat}/members/{user}/role",
	}
	got := append([]string(nil), GroupWriters...)
	sort.Strings(got)
	if strings.Join(got, "|") != strings.Join(want, "|") {
		t.Fatalf("GroupWriters changed:\n got %v\nwant %v", got, want)
	}
	r := newRig(t, nil)
	have := map[string]bool{}
	for _, rt := range r.api.routes() {
		have[rt.pattern] = true
	}
	for _, w := range GroupWriters {
		if !have[w] {
			t.Errorf("%s is listed but is not a route", w)
		}
	}
	// Every route that changes a group is listed: a new one cannot slip in unpinned.
	listed := map[string]bool{}
	for _, w := range append(append([]string(nil), GroupWriters...), ChatWriters...) {
		listed[w] = true
	}
	for pat := range have {
		method, path, _ := strings.Cut(pat, " ")
		writes := method == "POST" || method == "PUT" || method == "PATCH" || method == "DELETE"
		if pat == "POST /groups/resolve" {
			continue // a lookup: it changes nothing anywhere
		}
		if writes && (strings.Contains(path, "/members") || strings.Contains(path, "/group") || strings.Contains(path, "/leave")) && !listed[pat] {
			t.Errorf("%s changes a group but is not in GroupWriters", pat)
		}
	}
}

func TestTheBridgeSaysWhichGroupsItCanCreate_AndTheAnswerIsKept(t *testing.T) {
	g := newGroupRig(t, "telegram")
	code, out := g.do(t, "GET", "/groups/types?platform=telegram", g.tok, nil)
	if code != 200 {
		t.Fatalf("%d %v", code, out)
	}
	types := out["types"].([]any)
	if len(types) != 1 {
		t.Fatalf("types: %v", types)
	}
	ty := types[0].(map[string]any)
	name := ty["name"].(map[string]any)
	if ty["id"] != "group" || name["required"] != true || name["max_length"] != float64(100) {
		t.Fatalf("limits are the bridge's own: %v", ty)
	}
	dis := ty["disappear"].(map[string]any)["settings"].(map[string]any)
	if len(dis["timers"].([]any)) != 2 {
		t.Fatalf("disappearing timers: %v", dis)
	}
	manage := out["manage"].(map[string]any)
	if manage["rename"] != true || manage["topic"] != nil || manage["invite"] != true {
		t.Fatalf("what Telegram's bridge takes: %v", manage)
	}
	g.do(t, "GET", "/groups/types?platform=telegram", g.tok, nil)
	n := 0
	for _, c := range g.br.calls() {
		if strings.Contains(c, "/capabilities") {
			n++
		}
	}
	if n != 1 {
		t.Fatalf("the bridge was asked %d times, once is enough", n)
	}
}

func TestPlatformsTellWhatEachNetworkTakesFromTheMatrixSide(t *testing.T) {
	g := newGroupRig(t, "telegram")
	_, out := g.do(t, "GET", "/platforms", g.tok, nil)
	by := map[string]map[string]any{}
	for _, p := range out["platforms"].([]any) {
		m := p.(map[string]any)
		by[m["id"].(string)] = m
	}
	sig := by["signal"]["groups"].(map[string]any)
	if sig["roles"] != true || sig["kick"] != true {
		t.Fatalf("signal: %v", sig)
	}
	gm := by["gmessages"]["groups"].(map[string]any)
	if gm["rename"] != true || gm["invite"] != nil || gm["leave"] != nil {
		t.Fatalf("an SMS group can only be renamed: %v", gm)
	}
	if dc := by["discord"]["groups"].(map[string]any); len(dc) != 0 {
		t.Fatalf("the Discord bridge takes nothing from Matrix: %v", dc)
	}
}

func TestCreatingAGroupHandsTheBridgeWhatWasTyped_AndReturnsTheChat(t *testing.T) {
	g := newGroupRig(t, "telegram")
	code, out := g.do(t, "POST", "/groups", g.tok, map[string]any{"platform": "telegram", "login": "L1", "type": "group", "name": " Team ",
		"topic": "plans", "participants": []string{"15551230000", "15559998888"}, "avatar_mxc": "mxc://" + server + "/pic", "disappear_ms": 86400000})
	if code != 200 {
		t.Fatalf("%d %v", code, out)
	}
	if out["chat_id"] != chatOf("!new:"+server) || out["chat"] == nil {
		t.Fatalf("the new chat: %v", out)
	}
	failed := out["failed"].(map[string]any)
	if failed["15559998888"].(map[string]any)["reason"] != "They only let contacts add them" {
		t.Fatalf("the person who could not be added is told: %v", out)
	}
	var sent string
	for _, c := range g.br.calls() {
		if strings.Contains(c, "/create_group/group") {
			sent = c
		}
	}
	for _, want := range []string{"login_id=L1", `"name":{"name":"Team"}`, `"topic":{"topic":"plans"}`, `"participants":["15551230000","15559998888"]`,
		`"avatar":{"url":"mxc://s.test/pic"}`, `"disappear":{"timer":86400000,"type":"after_send"}`} {
		if !strings.Contains(sent, want) {
			t.Errorf("the bridge was sent %s\nmissing %s", sent, want)
		}
	}
}

func TestACreateTheBridgeRefusesIsPassedOnInItsOwnWords(t *testing.T) {
	g := newGroupRig(t, "telegram")
	code, out := g.do(t, "POST", "/groups", g.tok, map[string]any{"platform": "telegram", "type": "group", "participants": []string{"1"}})
	if code != 400 || errCode(out) != "M_INVALID_PARAM" || out["error"].(map[string]any)["message"] != "Name is required" {
		t.Fatalf("%d %v", code, out)
	}
	if code, _ := g.do(t, "POST", "/groups", g.tok, map[string]any{"platform": "telegram", "name": "x", "avatar_mxc": "https://evil/x"}); code != 400 {
		t.Fatalf("an avatar must be a picture this server stored, got %d", code)
	}
	if code, _ := g.do(t, "POST", "/groups", g.tok, map[string]any{"platform": "discord", "name": "x"}); code != 409 {
		t.Fatalf("a network that is not enabled: %d", code)
	}
}

func TestSomeoneIsLookedUpToBeAdded_AndAnUnknownOneIsNotFound(t *testing.T) {
	g := newGroupRig(t, "telegram")
	code, out := g.do(t, "POST", "/groups/resolve", g.tok, map[string]any{"platform": "telegram", "login": "L1", "identifier": "@deedee"})
	if code != 200 {
		t.Fatalf("%d %v", code, out)
	}
	c := out["contact"].(map[string]any)
	if c["name"] != "Dee" || !strings.HasPrefix(c["mxid"].(string), "@telegram_") {
		t.Fatalf("%v", c)
	}
	if code, out := g.do(t, "POST", "/groups/resolve", g.tok, map[string]any{"platform": "telegram", "identifier": "unknown"}); code != 404 || errCode(out) != "M_NOT_FOUND" {
		t.Fatalf("%d %v", code, out)
	}
}

func TestTheGroupPageHasTheMembers_AdminsFirst_AndOnlyWhatThePersonMayDo(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 50, false)
	g.waitChat(t, "!g:"+server)
	code, out := g.do(t, "GET", "/chats/"+chatOf("!g:"+server)+"/group", g.tok, nil)
	if code != 200 {
		t.Fatalf("%d %v", code, out)
	}
	grp := out["group"].(map[string]any)
	if grp["name"] != "Team" || grp["topic"] != "old topic" {
		t.Fatalf("%v", grp)
	}
	var order []string
	for _, m := range grp["members"].([]any) {
		mm := m.(map[string]any)
		order = append(order, mm["name"].(string))
	}
	if strings.Join(order, ",") != "Me,Bob,Ann,Cleo" {
		t.Fatalf("the bridge bot is not a member; admins first; invited last: %v", order)
	}
	can := out["can"].(map[string]any)
	// An admin in the room, but Telegram's bridge takes no topic and no admin roles from Matrix.
	if can["rename"] != true || can["invite"] != true || can["kick"] != true || can["avatar"] != true || can["leave"] != true || can["topic"] != false || can["roles"] != false {
		t.Fatalf("can: %v", can)
	}
	for _, m := range grp["members"].([]any) {
		mm := m.(map[string]any)
		if mm["name"] == "Ann" && mm["can_remove"] != true {
			t.Errorf("an admin can remove an ordinary member: %v", mm)
		}
		if mm["name"] == "Ann" && mm["can_set_role"] == true {
			t.Errorf("Telegram's bridge does not take roles: %v", mm)
		}
		if mm["name"] == "Bob" && mm["can_remove"] == true {
			t.Errorf("another admin cannot be removed by an equal: %v", mm)
		}
	}
}

func TestRenamingWaitsForTheNetwork_AndTellsWhatItSaid(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 50, false)
	g.waitChat(t, "!g:"+server)
	path := "/chats/" + chatOf("!g:"+server) + "/group"

	code, out := g.do(t, "PATCH", path, g.tok, map[string]any{"name": " Crew "})
	if code != 200 || out["ok"] != true {
		t.Fatalf("accepted: %d %v", code, out)
	}
	if puts := g.hs.putsList(); len(puts) != 1 || puts[0] != `m.room.name/ {"name":"Crew"}` {
		t.Fatalf("what was written: %v", puts)
	}

	g.hs.status = func(string, string, map[string]any) string { return "fail:Only admins can rename this group" }
	code, out = g.do(t, "PATCH", path, g.tok, map[string]any{"name": "Nope"})
	if code != 422 || errCode(out) != "network_refused" || !strings.Contains(out["error"].(map[string]any)["message"].(string), "Only admins can rename this group") {
		t.Fatalf("refused: %d %v", code, out)
	}

	g.hs.status = func(string, string, map[string]any) string { return "silent" }
	code, out = g.do(t, "PATCH", path, g.tok, map[string]any{"name": "Quiet"})
	if code != 200 || out["pending"] != true || out["ok"] == true {
		t.Fatalf("no answer in time is pending, not success: %d %v", code, out)
	}
}

func TestWhatTheNetworkDoesNotTakeIsRefusedBeforeAnythingIsSent(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 100, false)
	g.waitChat(t, "!g:"+server)
	base := "/chats/" + chatOf("!g:"+server)
	for _, c := range []struct {
		method, path string
		body         any
	}{
		{"PATCH", base + "/group", map[string]any{"topic": "x"}},
		{"PUT", base + "/members/" + g.hs.ghost(1) + "/role", map[string]any{"role": "admin"}},
	} {
		code, out := g.do(t, c.method, c.path, g.tok, c.body)
		if code != 422 || errCode(out) != "not_supported_here" {
			t.Errorf("%s %s: %d %v", c.method, c.path, code, out)
		}
	}
	if puts := g.hs.putsList(); len(puts) != 0 {
		t.Fatalf("nothing may reach the homeserver: %v", puts)
	}
}

func TestAMemberWhoMayNotEditTheGroupIsToldSo(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 0, false) // an ordinary member of a locked group
	g.waitChat(t, "!g:"+server)
	code, out := g.do(t, "PATCH", "/chats/"+chatOf("!g:"+server)+"/group", g.tok, map[string]any{"name": "Mine now"})
	if code != 403 || errCode(out) != "not_allowed_in_group" {
		t.Fatalf("%d %v", code, out)
	}
	_, info := g.do(t, "GET", "/chats/"+chatOf("!g:"+server)+"/group", g.tok, nil)
	if can := info["can"].(map[string]any); can["rename"] != false || can["invite"] != false || can["kick"] != false || can["leave"] != true {
		t.Fatalf("an ordinary member can only leave: %v", can)
	}
	// Where the group lets everyone edit its details, the same person can.
	g.hs.addGroup("!open:"+server, 0, true)
	g.waitChat(t, "!open:"+server)
	if code, out := g.do(t, "PATCH", "/chats/"+chatOf("!open:"+server)+"/group", g.tok, map[string]any{"name": "Ours"}); code != 200 {
		t.Fatalf("an open group: %d %v", code, out)
	}
}

func TestAddingSomeoneInvitesOnlyThatNetworksPeople(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 50, false)
	g.waitChat(t, "!g:"+server)
	path := "/chats/" + chatOf("!g:"+server) + "/members"
	code, out := g.do(t, "POST", path, g.tok, map[string]any{"user": "@telegram_15551230000:" + server})
	if code != 200 || out["ok"] != true {
		t.Fatalf("%d %v", code, out)
	}
	if puts := g.hs.putsList(); len(puts) != 1 || puts[0] != `m.room.member/@telegram_15551230000:s.test {"membership":"invite"}` {
		t.Fatalf("%v", puts)
	}
	for _, bad := range []string{"@someone:" + server, "@aseman_" + acctB + ":" + server, "@whatsapp_1:" + server, "@telegram_1:other.org", "telegram_1", ""} {
		if code, out := g.do(t, "POST", path, g.tok, map[string]any{"user": bad}); code != 400 {
			t.Errorf("%q must not be invited: %d %v", bad, code, out)
		}
	}
	if puts := g.hs.putsList(); len(puts) != 1 {
		t.Fatalf("only the one valid invite was sent: %v", puts)
	}
}

func TestRemovingAndLeaving(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 50, false)
	g.waitChat(t, "!g:"+server)
	base := "/chats/" + chatOf("!g:"+server)
	code, out := g.do(t, "DELETE", base+"/members/"+url.PathEscape(g.hs.ghost(1)), g.tok, nil)
	if code != 200 || out["ok"] != true {
		t.Fatalf("%d %v", code, out)
	}
	// An equal cannot be removed: the homeserver says no.
	if code, out := g.do(t, "DELETE", base+"/members/"+url.PathEscape(g.hs.ghost(2)), g.tok, nil); code != 403 || errCode(out) != "not_allowed_in_group" {
		t.Fatalf("%d %v", code, out)
	}
	// You do not remove yourself or the bridge's bot.
	for _, who := range []string{g.hs.me, g.hs.bot} {
		if code, _ := g.do(t, "DELETE", base+"/members/"+url.PathEscape(who), g.tok, nil); code != 400 {
			t.Errorf("%s: %d", who, code)
		}
	}
	code, out = g.do(t, "POST", base+"/leave", g.tok, nil)
	if code != 200 || out["ok"] != true || out["unconfirmed"] != true || out["pending"] == true {
		t.Fatalf("%d %v", code, out)
	}
	puts := g.hs.putsList()
	if puts[len(puts)-1] != `m.room.member/`+g.hs.me+` {"membership":"leave"}` {
		t.Fatalf("leaving is the person's own membership going to leave: %v", puts)
	}
}

func TestMakingSomeoneAnAdminChangesOnlyTheirLevel(t *testing.T) {
	g := newGroupRig(t, "signal")
	g.hs.addGroup("!g:"+server, 100, false)
	g.waitChat(t, "!g:"+server)
	base := "/chats/" + chatOf("!g:"+server)
	ann := url.PathEscape(g.hs.ghost(1))
	code, out := g.do(t, "PUT", base+"/members/"+ann+"/role", g.tok, map[string]any{"role": "admin"})
	if code != 200 || out["ok"] != true {
		t.Fatalf("%d %v", code, out)
	}
	var written map[string]any
	puts := g.hs.putsList()
	_ = json.Unmarshal([]byte(strings.SplitN(puts[len(puts)-1], " ", 2)[1]), &written)
	users := written["users"].(map[string]any)
	if users[g.hs.ghost(1)] != float64(50) || users[g.hs.me] != float64(100) || users[g.hs.ghost(2)] != float64(50) || written["kick"] != float64(50) {
		t.Fatalf("everything else in the power levels is kept: %v", written)
	}
	code, _ = g.do(t, "PUT", base+"/members/"+ann+"/role", g.tok, map[string]any{"role": "member"})
	puts = g.hs.putsList()
	_ = json.Unmarshal([]byte(strings.SplitN(puts[len(puts)-1], " ", 2)[1]), &written)
	if _, still := written["users"].(map[string]any)[g.hs.ghost(1)]; still || code != 200 {
		t.Fatalf("a member again has no entry: %v", written)
	}
	if code, _ := g.do(t, "PUT", base+"/members/"+ann+"/role", g.tok, map[string]any{"role": "owner"}); code != 400 {
		t.Fatalf("only admin or member: %d", code)
	}
	if code, _ := g.do(t, "PUT", base+"/members/"+url.PathEscape(g.hs.me)+"/role", g.tok, map[string]any{"role": "member"}); code != 403 {
		t.Fatalf("you cannot change your own role: %d", code)
	}
}

func TestOneToOneChatsHaveNoGroupPage(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!dm:"+server, 50, false)
	g.hs.rooms["!dm:"+server].state["m.bridge|k"]["com.beeper.room_type.v2"] = "dm"
	g.waitChat(t, "!dm:"+server)
	if code, out := g.do(t, "GET", "/chats/"+chatOf("!dm:"+server)+"/group", g.tok, nil); code != 400 {
		t.Fatalf("%d %v", code, out)
	}
	if code, _ := g.do(t, "POST", "/chats/"+chatOf("!dm:"+server)+"/leave", g.tok, nil); code != 400 {
		t.Fatalf("leave: %d", code)
	}
}

func TestOnlyTheBridgeBotsWordCountsForAChange(t *testing.T) {
	// Someone else in the room posting a SUCCESS for the event must not make a refused change look done.
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 50, false)
	g.waitChat(t, "!g:"+server)
	g.hs.status = func(string, string, map[string]any) string { return "silent" }
	go func() {
		time.Sleep(100 * time.Millisecond)
		g.hs.mu.Lock()
		g.hs.rooms["!g:"+server].pending = append(g.hs.rooms["!g:"+server].pending, map[string]any{"type": "com.beeper.message_send_status", "sender": "@mallory:" + server, "event_id": "$m", "origin_server_ts": 3,
			"content": map[string]any{"m.relates_to": map[string]any{"event_id": "$ev1"}, "status": "SUCCESS"}})
		g.hs.mu.Unlock()
	}()
	code, out := g.do(t, "PATCH", "/chats/"+chatOf("!g:"+server)+"/group", g.tok, map[string]any{"name": "X"})
	if code != 200 || out["ok"] == true || out["pending"] != true {
		t.Fatalf("a stranger's success is not the bridge's: %d %v", code, out)
	}
}

func TestAGroupPictureIsOnlyAPictureOfASaneSize(t *testing.T) {
	g := newGroupRig(t, "telegram")
	code, out := g.rawDo(t, "POST", "/uploads/avatar", "image/png", []byte("\x89PNGxx"))
	if code != 200 || !strings.HasPrefix(out["mxc"].(string), "mxc://"+server+"/") {
		t.Fatalf("%d %v", code, out)
	}
	if code, _ := g.rawDo(t, "POST", "/uploads/avatar", "text/html", []byte("<script>")); code != http.StatusUnsupportedMediaType {
		t.Fatalf("html is not a picture: %d", code)
	}
	if code, _ := g.rawDo(t, "POST", "/uploads/avatar", "image/png", bytes.Repeat([]byte("a"), maxAvatar+1)); code != http.StatusRequestEntityTooLarge {
		t.Fatalf("too large: %d", code)
	}
}

func TestAChatWithNoMessagesIsPlacedByWhenItsRoomWasMade_NotLeftToTheEnd(t *testing.T) {
	g := newGroupRig(t, "telegram")
	g.hs.addGroup("!g:"+server, 50, false)
	g.waitChat(t, "!g:"+server)
	_, out := g.do(t, "GET", "/chats", g.tok, nil)
	chats := out["chats"].([]any)
	if len(chats) != 1 {
		t.Fatalf("%v", chats)
	}
	c := chats[0].(map[string]any)
	if c["activity_at"] != float64(roomMadeAt) || c["last"] != nil {
		t.Fatalf("a chat with no message has a time, and no last message: %v", c)
	}
}
