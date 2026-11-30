package hub

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/store"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// A real Synapse is needed (see the matrix package's integration test), and
// the bridge's own appservice token: a bridge owns its ghosts' namespace
// exclusively, so acting as one of its ghosts with that token is exactly what
// a bridge does. ASEMAN_TEST_BRIDGE_AS_TOKEN / _GHOST_PREFIX / _BOT name it.
type env struct {
	gw, bridge *matrix.Client
	server     string
	prefix     string
	bot        string
}

func realEnv(t *testing.T) *env {
	t.Helper()
	base, tok, server := os.Getenv("ASEMAN_TEST_SYNAPSE"), os.Getenv("ASEMAN_TEST_AS_TOKEN"), os.Getenv("ASEMAN_TEST_SERVER_NAME")
	btok, prefix, bot := os.Getenv("ASEMAN_TEST_BRIDGE_AS_TOKEN"), os.Getenv("ASEMAN_TEST_GHOST_PREFIX"), os.Getenv("ASEMAN_TEST_BRIDGE_BOT")
	if base == "" || tok == "" || server == "" || btok == "" || prefix == "" || bot == "" {
		t.Skip("needs a real Synapse with the gateway and a bridge appservice registered (see docs/messenger-bridges-plan.md)")
	}
	return &env{gw: matrix.New(base, tok), bridge: matrix.New(base, btok), server: server, prefix: prefix, bot: bot}
}

func newHub(t *testing.T, e *env) *Hub {
	t.Helper()
	st, err := store.Open(filepath.Join(t.TempDir(), "state.json"))
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	t.Cleanup(cancel)
	h := New(ctx, e.gw, e.server, st, slog.New(slog.NewTextHandler(io.Discard, nil)))
	h.SyncTimeout = 2 * time.Second
	return h
}

// next waits for an event satisfying pick.
func next(t *testing.T, ch <-chan unified.Event, what string, pick func(unified.Event) bool) unified.Event {
	t.Helper()
	deadline := time.After(25 * time.Second)
	for {
		select {
		case e, ok := <-ch:
			if !ok {
				t.Fatalf("stream closed while waiting for %s", what)
			}
			if pick(e) {
				return e
			}
		case <-deadline:
			t.Fatalf("timed out waiting for %s", what)
		}
	}
}

func TestHubAgainstARealHomeserver(t *testing.T) {
	e := realEnv(t)
	h := newHub(t, e)
	ctx, cancel := context.WithTimeout(context.Background(), 90*time.Second)
	defer cancel()

	acct := hex32(time.Now().UnixNano())
	alice, err := h.User(ctx, acct)
	if err != nil {
		t.Fatal(err)
	}
	if err := alice.Ready(ctx); err != nil {
		t.Fatal(err)
	}
	events, stop := alice.Subscribe()
	defer stop()

	// ── the bridge makes a DM and invites the person ──────────────────────
	ghostLocal := e.prefix + hex32(time.Now().UnixNano())[:12]
	ghostMXID := "@" + ghostLocal + ":" + e.server
	if err := e.bridge.Register(ctx, ghostLocal); err != nil {
		t.Fatal(err)
	}
	ghost := e.bridge.As(ghostMXID)
	botMXID := "@" + e.bot + ":" + e.server
	if err := ghost.Raw(ctx, "PUT", "/_matrix/client/v3/profile/"+ghostMXID+"/displayname", map[string]any{"displayname": "Carol (Telegram)"}, nil); err != nil {
		t.Fatal(err)
	}
	var created struct {
		RoomID string `json:"room_id"`
	}
	features := `{"reply":2,"edit":1,"edit_max_age":900,"delete":0,"reaction":2,"thread":0,"max_text_length":20,"read_receipts":true,"typing_notifications":true,
	  "file":{"m.image":{"mime_types":{"image/png":2},"max_size":100}}}`
	var featuresContent, bridgeContent map[string]any
	_ = json.Unmarshal([]byte(features), &featuresContent)
	_ = json.Unmarshal([]byte(`{"bridgebot":"`+botMXID+`","creator":"`+botMXID+`","protocol":{"id":"telegram","displayname":"Telegram"},"channel":{"id":"4242","fi.mau.receiver":"login-1"},"com.beeper.room_type.v2":"dm"}`), &bridgeContent)
	if err := ghost.Raw(ctx, "POST", "/_matrix/client/v3/createRoom", map[string]any{
		"invite": []string{alice.MXID}, "preset": "private_chat", "is_direct": true,
		"initial_state": []map[string]any{
			{"type": "m.bridge", "state_key": "fi.mau.telegram://telegram/4242", "content": bridgeContent},
			{"type": "com.beeper.room_features", "state_key": "", "content": featuresContent},
		}}, &created); err != nil {
		t.Fatal(err)
	}
	room := created.RoomID
	chatID := unified.ChatID(room)

	chat := next(t, events, "the bridged chat to appear", func(e unified.Event) bool {
		return e.Type == "chat" && e.ChatID == chatID && e.Chat.Platform != ""
	}).Chat
	if chat.Platform != "telegram" || chat.Kind != unified.KindDM || chat.RemoteID != "4242" || chat.LoginID != "login-1" {
		t.Fatalf("%+v", chat)
	}
	if !chat.Caps.Reply || !chat.Caps.Edit || chat.Caps.Delete || chat.Caps.MaxText != 20 || !chat.Caps.Files || chat.Caps.MaxFileBytes != 100 {
		t.Fatalf("caps must come from the bridge's room features: %+v", chat.Caps)
	}
	if chat.AgentAccess {
		t.Fatal("agents must have no access until the person grants it")
	}

	// ── messages, edits, reactions, redactions from the remote side ─────────
	msgID, err := ghost.Send(ctx, room, "m.room.message", "g1", map[string]any{"msgtype": "m.text", "body": "hello from Telegram"})
	if err != nil {
		t.Fatal(err)
	}
	m := next(t, events, "the remote message", func(e unified.Event) bool { return e.Type == "message" && e.Message.ID == msgID }).Message
	if m.Body != "hello from Telegram" || m.Sender.Me || m.Sender.Name != "Carol (Telegram)" || m.ChatID != chatID {
		t.Fatalf("%+v", m)
	}
	if _, err := ghost.Send(ctx, room, "m.room.message", "g2", map[string]any{"msgtype": "m.text", "body": "* hello again",
		"m.new_content": map[string]any{"msgtype": "m.text", "body": "hello again"}, "m.relates_to": map[string]any{"rel_type": "m.replace", "event_id": msgID}}); err != nil {
		t.Fatal(err)
	}
	up := next(t, events, "the edit", func(e unified.Event) bool { return e.Type == "message_update" && e.Message.ID == msgID }).Message
	if up.Body != "hello again" || !up.Edited {
		t.Fatalf("%+v", up)
	}
	if _, err := ghost.Send(ctx, room, "m.reaction", "g3", map[string]any{"m.relates_to": map[string]any{"rel_type": "m.annotation", "event_id": msgID, "key": "👍"}}); err != nil {
		t.Fatal(err)
	}
	re := next(t, events, "the reaction", func(e unified.Event) bool {
		return e.Type == "message_update" && e.Message.ID == msgID && len(e.Message.Reactions) == 1
	}).Message
	if re.Reactions[0].Key != "👍" || re.Reactions[0].Mine {
		t.Fatalf("%+v", re.Reactions)
	}

	// ── the person answers: reply, then react, then take the reaction back ──
	replyID, err := alice.Send(ctx, chatID, SendReq{Text: "hi Carol", ReplyTo: msgID, Txn: "txn-reply-1"})
	if err != nil {
		t.Fatal(err)
	}
	if again, err := alice.Send(ctx, chatID, SendReq{Text: "hi Carol", ReplyTo: msgID, Txn: "txn-reply-1"}); err != nil || again != replyID {
		t.Fatalf("a retry with the same txn must not send twice: %q %q %v", again, replyID, err)
	}
	mine := next(t, events, "my own message", func(e unified.Event) bool { return e.Type == "message" && e.Message.ID == replyID }).Message
	if !mine.Sender.Me || mine.ReplyTo != msgID {
		t.Fatalf("%+v", mine)
	}
	if err := alice.React(ctx, chatID, msgID, "❤", true); err != nil {
		t.Fatal(err)
	}
	next(t, events, "my reaction", func(e unified.Event) bool {
		if e.Type != "message_update" || e.Message.ID != msgID {
			return false
		}
		for _, r := range e.Message.Reactions {
			if r.Key == "❤" && r.Mine {
				return true
			}
		}
		return false
	})
	if err := alice.React(ctx, chatID, msgID, "❤", false); err != nil {
		t.Fatal(err)
	}
	next(t, events, "my reaction withdrawn", func(e unified.Event) bool {
		if e.Type != "message_update" || e.Message.ID != msgID {
			return false
		}
		for _, r := range e.Message.Reactions {
			if r.Key == "❤" {
				return false
			}
		}
		return true
	})

	// ── limits come from the bridge ─────────────────────────────────────────
	if _, err := alice.Send(ctx, chatID, SendReq{Text: strings.Repeat("x", 21)}); !errors.Is(err, ErrTooLong) {
		t.Fatalf("this network allows 20 characters: %v", err)
	}
	if err := alice.Delete(ctx, chatID, replyID); !errors.Is(err, ErrNotAllowed) {
		t.Fatalf("this network cannot delete: %v", err)
	}
	if _, err := alice.Send(ctx, chatID, SendReq{Text: "x", Thread: msgID}); !errors.Is(err, ErrNotAllowed) {
		t.Fatalf("this network has no threads: %v", err)
	}
	if _, err := alice.Send(ctx, chatID, SendReq{Text: "edited", EditOf: msgID}); !errors.Is(err, ErrNotYours) {
		t.Fatalf("nobody edits someone else's message: %v", err)
	}
	if _, err := alice.Send(ctx, chatID, SendReq{Text: "  "}); !errors.Is(err, ErrEmpty) {
		t.Fatalf("%v", err)
	}
	if _, err := alice.Send(ctx, chatID, SendReq{Text: "x", Txn: "bad txn!"}); !errors.Is(err, ErrBadTxn) {
		t.Fatalf("%v", err)
	}
	if _, err := alice.SendMedia(ctx, chatID, MediaReq{Name: "big.png", Mime: "image/png", Size: 101, Body: bytes.NewReader(make([]byte, 101))}); !errors.Is(err, ErrFileTooBig) {
		t.Fatalf("%v", err)
	}
	if id, err := alice.SendMedia(ctx, chatID, MediaReq{Name: "ok.png", Mime: "image/png", Size: 10, Body: bytes.NewReader([]byte("0123456789")), Caption: "a picture"}); err != nil || id == "" {
		t.Fatalf("%v", err)
	}
	img := next(t, events, "my picture", func(e unified.Event) bool { return e.Type == "message" && e.Message.Kind == "image" }).Message
	if img.Media == nil || img.Body != "a picture" || img.Media.Mime != "image/png" {
		t.Fatalf("%+v", img)
	}
	md, err := alice.OpenMedia(ctx, strings.TrimPrefix(img.Media.URL, "media/"))
	if err != nil {
		t.Fatal(err)
	}
	data, _ := io.ReadAll(md.Body)
	md.Body.Close()
	if string(data) != "0123456789" {
		t.Fatalf("media: %q", data)
	}
	if _, err := alice.OpenMedia(ctx, unified.MediaToken("http://evil.example/x")); err == nil {
		t.Fatal("only mxc media may be opened")
	}

	// ── the remote deletes a message ────────────────────────────────────────
	if err := ghost.Redact(ctx, room, msgID, "g4", ""); err != nil {
		t.Fatal(err)
	}
	gone := next(t, events, "the redaction", func(e unified.Event) bool {
		return e.Type == "message_update" && e.Message.ID == msgID && e.Message.Redacted
	}).Message
	if gone.Body != "" {
		t.Fatalf("%+v", gone)
	}

	// ── history, chats list, read marker, consent ───────────────────────────
	page, err := alice.History(ctx, chatID, "", 50)
	if err != nil || len(page.Messages) < 3 {
		t.Fatalf("%v %+v", err, page)
	}
	foundRedacted := false
	for _, pm := range page.Messages {
		if pm.ID == msgID && pm.Redacted {
			foundRedacted = true
		}
	}
	if !foundRedacted {
		t.Fatalf("history must apply the redaction: %+v", page.Messages)
	}
	if err := alice.MarkRead(ctx, chatID, ""); err != nil {
		t.Fatal(err)
	}
	if chats := alice.Chats(); len(chats) != 1 || chats[0].ID != chatID || chats[0].Last == nil {
		t.Fatalf("%+v", chats)
	}
	granted, err := alice.SetAgentAccess(chatID, true)
	if err != nil || !granted.AgentAccess {
		t.Fatalf("%v %+v", err, granted)
	}
	// Consent survives a restart of the gateway.
	h2 := New(ctx, e.gw, e.server, h.Store, nil)
	h2.SyncTimeout = 2 * time.Second
	again, err := h2.User(ctx, acct)
	if err != nil || again.Ready(ctx) != nil {
		t.Fatal(err)
	}
	if c, err := again.Chat(chatID); err != nil || !c.AgentAccess {
		t.Fatalf("the consent flag was lost: %v %+v", err, c)
	}
	if revoked, _ := again.SetAgentAccess(chatID, false); revoked.AgentAccess {
		t.Fatal("revoking must work")
	}

	// ── a room no bridge made is never a chat, and is not even joined ─────
	bobAcct := hex32(time.Now().UnixNano() + 7)
	bob, err := h.User(ctx, bobAcct)
	if err != nil {
		t.Fatal(err)
	}
	var plain struct {
		RoomID string `json:"room_id"`
	}
	if err := e.gw.As(bob.MXID).Raw(ctx, "POST", "/_matrix/client/v3/createRoom", map[string]any{"invite": []string{alice.MXID}, "name": "not bridged"}, &plain); err != nil {
		t.Fatal(err)
	}
	time.Sleep(4 * time.Second) // a few sync rounds
	for _, c := range alice.Chats() {
		if c.ID == unified.ChatID(plain.RoomID) {
			t.Fatal("a room no bridge made must not be a chat")
		}
	}
	if _, err := alice.Chat(unified.ChatID(plain.RoomID)); !errors.Is(err, ErrNoSuchChat) {
		t.Fatalf("%v", err)
	}
	if _, err := alice.Send(ctx, unified.ChatID(plain.RoomID), SendReq{Text: "x"}); !errors.Is(err, ErrNoSuchChat) {
		t.Fatalf("the gateway must refuse to write to rooms that are not bridged chats: %v", err)
	}
	// A person cannot reach another person's chat.
	if _, err := bob.Chat(chatID); !errors.Is(err, ErrNoSuchChat) {
		t.Fatalf("bob must not see alice's chat: %v", err)
	}
	if _, err := bob.Send(ctx, chatID, SendReq{Text: "intruder"}); !errors.Is(err, ErrNoSuchChat) {
		t.Fatalf("bob must not write to alice's chat: %v", err)
	}
}

// hex32 makes a valid 32-hex account id from a number.
func hex32(n int64) string {
	const digits = "0123456789abcdef"
	out := make([]byte, 32)
	for i := range out {
		out[i] = '0'
	}
	for i := 31; n > 0 && i >= 0; i-- {
		out[i] = digits[n%16]
		n /= 16
	}
	return string(out)
}
