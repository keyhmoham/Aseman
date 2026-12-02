package unified

import (
	"encoding/json"
	"reflect"
	"strings"
	"testing"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
)

const (
	me    = "@aseman_0000000000000001abcdefabcdefabcd:s.test"
	ghost = "@telegram_42:s.test"
	room  = "!room:s.test"
)

func ev(id, typ, sender string, ts int64, content string) matrix.Event {
	return matrix.Event{EventID: id, Type: typ, Sender: sender, OriginServerTS: ts, Content: json.RawMessage(content)}
}

func state(typ, key, content string) matrix.Event {
	e := ev("", typ, "@x:s.test", 0, content)
	e.StateKey = &key
	return e
}

func bridgedRoom() *RoomInfo {
	r := NewRoomInfo(room)
	r.ApplyState([]matrix.Event{
		state("m.room.member", ghost, `{"membership":"join","displayname":"Alice","avatar_url":"mxc://s.test/av"}`),
		state("m.room.member", me, `{"membership":"join","displayname":"Me"}`),
		state("m.bridge", "fi.mau.telegram://telegram/42", `{"bridgebot":"@telegrambot:s.test","protocol":{"id":"telegram"},"channel":{"id":"42","fi.mau.receiver":"login1"},"com.beeper.room_type.v2":"dm"}`),
	})
	return r
}

func TestRoomInfoReadsTheBridgeStateAndNamesADMAfterThePeer(t *testing.T) {
	r := bridgedRoom()
	if !r.Bridged() || r.Platform != "telegram" || r.RemoteID != "42" || r.LoginID != "login1" || r.Kind() != KindDM {
		t.Fatalf("%+v", r)
	}
	if got := r.Title(me); got != "Alice" {
		t.Fatalf("a DM without a name is called after the other person, got %q", got)
	}
	r.Heroes = []string{ghost}
	r.ApplyState([]matrix.Event{state("m.room.name", "", `{"name":"Work chat"}`)})
	if r.Title(me) != "Work chat" {
		t.Fatal("an explicit room name wins")
	}
}

func TestRoomWithoutABridgeIsNotBridged(t *testing.T) {
	r := NewRoomInfo("!native:s.test")
	r.ApplyState([]matrix.Event{state("m.room.name", "", `{"name":"native"}`)})
	if r.Bridged() {
		t.Fatal("rooms no bridge made must not be shown")
	}
}

func TestKindsAndWorkspace(t *testing.T) {
	for typ, want := range map[string]Kind{"dm": KindDM, "group_dm": KindGroup, "": KindChannel, "space": KindChannel} {
		r := NewRoomInfo(room)
		r.RoomType = typ
		if r.Kind() != want {
			t.Errorf("%q -> %v want %v", typ, r.Kind(), want)
		}
	}
	r := NewRoomInfo(room)
	r.ApplyState([]matrix.Event{state("m.bridge", "k", `{"protocol":{"id":"slack"},"network":{"displayname":"Acme"},"channel":{"id":"C1"}}`)})
	if r.Workspace != "Acme" {
		t.Fatalf("workspace: %q", r.Workspace)
	}
}

func TestCapsAreOnlyWhatTheBridgeClaims(t *testing.T) {
	r := NewRoomInfo(room)
	if !reflect.DeepEqual(r.Caps(), Caps{}) {
		t.Fatal("no features event means text only")
	}
	r.ApplyState([]matrix.Event{state("com.beeper.room_features", "", `{"reply":2,"edit":1,"edit_max_age":900,"delete":0,"reaction":2,"thread":-1,"max_text_length":4096,"read_receipts":true,"typing_notifications":false,
	  "file":{"m.image":{"mime_types":{"image/png":2,"image/gif":0},"max_size":10485760},"m.file":{"mime_types":{"*/*":-1},"max_size":2097152}}}`)})
	c := r.Caps()
	if !c.Reply || !c.Edit || c.Delete || !c.Reaction || c.Thread || c.MaxText != 4096 || !c.ReadReceipts || c.Typing {
		t.Fatalf("%+v", c)
	}
	if !c.Files || c.MaxFileBytes != 10485760 || c.EditMaxAge != 900 {
		t.Fatalf("files: %+v", c)
	}
}

func TestPlainMessageSenderAndMe(t *testing.T) {
	msgs := Build(me, bridgedRoom(), []matrix.Event{
		ev("$2", "m.room.message", me, 20, `{"msgtype":"m.text","body":"hi alice"}`),
		ev("$1", "m.room.message", ghost, 10, `{"msgtype":"m.text","body":"hello"}`),
	})
	if len(msgs) != 2 || msgs[0].ID != "$1" || msgs[1].ID != "$2" {
		t.Fatalf("a batch is ordered by time, not arrival: %+v", msgs)
	}
	if msgs[0].Sender.Name != "Alice" || msgs[0].Sender.Me || !msgs[1].Sender.Me || msgs[0].Sender.Avatar == "" {
		t.Fatalf("%+v %+v", msgs[0].Sender, msgs[1].Sender)
	}
	if msgs[0].ChatID != ChatID(room) {
		t.Fatal("chat id")
	}
}

func TestMediaGetsAnOpaqueGatewayURLNotAnMXC(t *testing.T) {
	m := Build(me, bridgedRoom(), []matrix.Event{ev("$1", "m.room.message", ghost, 1,
		`{"msgtype":"m.image","body":"cat.png","url":"mxc://s.test/abc","info":{"mimetype":"image/png","size":1234,"w":10,"h":20}}`)})[0]
	if m.Kind != "image" || m.Media == nil || m.Media.Mime != "image/png" || m.Media.Width != 10 || m.Media.Height != 20 || m.Media.Name != "cat.png" {
		t.Fatalf("%+v", m)
	}
	if strings.Contains(m.Media.URL, "mxc://") || !strings.HasPrefix(m.Media.URL, "media/") {
		t.Fatalf("must not leak the homeserver's address: %q", m.Media.URL)
	}
	tok := strings.TrimPrefix(m.Media.URL, "media/")
	if mxc, ok := MXC(tok); !ok || mxc != "mxc://s.test/abc" {
		t.Fatal("token must round trip")
	}
}

func TestVoiceNotesAndStickersAndLocations(t *testing.T) {
	r := bridgedRoom()
	got := Build(me, r, []matrix.Event{
		ev("$v", "m.room.message", ghost, 1, `{"msgtype":"m.audio","body":"v","url":"mxc://s.test/v","info":{"duration":4000},"org.matrix.msc3245.voice":{}}`),
		ev("$s", "m.sticker", ghost, 2, `{"body":"smile","url":"mxc://s.test/s","info":{"mimetype":"image/webp"}}`),
		ev("$l", "m.room.message", ghost, 3, `{"msgtype":"m.location","body":"here","geo_uri":"geo:1.5,2.5"}`),
	})
	if !got[0].Media.Voice || got[0].Media.Duration != 4000 || got[1].Kind != "sticker" || got[2].Location != "1.5,2.5" {
		t.Fatalf("%+v %+v %+v", got[0], got[1], got[2])
	}
}

func TestReplyAndThreadRelations(t *testing.T) {
	got := Build(me, bridgedRoom(), []matrix.Event{
		ev("$1", "m.room.message", ghost, 1, `{"msgtype":"m.text","body":"q"}`),
		ev("$2", "m.room.message", me, 2, `{"msgtype":"m.text","body":"a","m.relates_to":{"m.in_reply_to":{"event_id":"$1"}}}`),
		ev("$3", "m.room.message", me, 3, `{"msgtype":"m.text","body":"t","m.relates_to":{"rel_type":"m.thread","event_id":"$1","m.in_reply_to":{"event_id":"$1"}}}`),
	})
	if got[1].ReplyTo != "$1" || got[2].Thread != "$1" {
		t.Fatalf("%+v %+v", got[1], got[2])
	}
}

func TestEditsApplyOnlyFromTheAuthor(t *testing.T) {
	edit := func(id, who, body string, ts int64) matrix.Event {
		return ev(id, "m.room.message", who, ts, `{"msgtype":"m.text","body":"* `+body+`","m.new_content":{"msgtype":"m.text","body":"`+body+`"},"m.relates_to":{"rel_type":"m.replace","event_id":"$1"}}`)
	}
	got := Build(me, bridgedRoom(), []matrix.Event{
		ev("$1", "m.room.message", ghost, 1, `{"msgtype":"m.text","body":"orginal"}`),
		edit("$e1", ghost, "original", 2),
		edit("$e2", me, "hijacked", 3), // not the author
	})
	if len(got) != 1 || got[0].Body != "original" || !got[0].Edited {
		t.Fatalf("an edit by anyone but the author must be ignored: %+v", got)
	}
}

func TestReactionsAreCountedDedupedAndRetractable(t *testing.T) {
	react := func(id, who, key string, ts int64) matrix.Event {
		return ev(id, "m.reaction", who, ts, `{"m.relates_to":{"rel_type":"m.annotation","event_id":"$1","key":"`+key+`"}}`)
	}
	a := NewAggregator(me, bridgedRoom())
	a.Add(ev("$1", "m.room.message", ghost, 1, `{"msgtype":"m.text","body":"hi"}`))
	a.Add(react("$r1", ghost, "👍", 2))
	a.Add(react("$r2", me, "👍", 3))
	a.Add(react("$r3", me, "❤", 4))
	a.Add(react("$r1", ghost, "👍", 2)) // the same event again
	m := a.Messages()[0]
	if len(m.Reactions) != 2 || m.Reactions[0].Key != "👍" || m.Reactions[0].Count != 2 || !m.Reactions[0].Mine || m.Reactions[1].Count != 1 {
		t.Fatalf("%+v", m.Reactions)
	}
	// Retracting a reaction is a redaction of the reaction event.
	ch := a.Add(matrix.Event{EventID: "$x", Type: "m.room.redaction", Sender: me, Redacts: "$r2", Content: json.RawMessage(`{}`)})
	if len(ch) != 1 || ch[0].New {
		t.Fatalf("%+v", ch)
	}
	byKey := map[string]Reaction{}
	for _, r := range a.Messages()[0].Reactions {
		byKey[r.Key] = r
	}
	if byKey["👍"].Count != 1 || byKey["👍"].Mine || byKey["❤"].Count != 1 || !byKey["❤"].Mine || len(byKey) != 2 {
		t.Fatalf("after retracting: %+v", byKey)
	}
	// A reaction to a message the room never showed is ignored, not invented.
	if len(a.Add(ev("$r9", "m.reaction", me, 9, `{"m.relates_to":{"rel_type":"m.annotation","event_id":"$nope","key":"x"}}`))) != 0 {
		t.Fatal("reaction to an unknown message")
	}
}

func TestRedactionClearsAMessageAndBothRedactsFormsWork(t *testing.T) {
	for name, red := range map[string]matrix.Event{
		"top-level":  {EventID: "$x", Type: "m.room.redaction", Sender: ghost, Redacts: "$1", Content: json.RawMessage(`{}`)},
		"in-content": ev("$x", "m.room.redaction", ghost, 5, `{"redacts":"$1"}`),
	} {
		a := NewAggregator(me, bridgedRoom())
		a.Add(ev("$1", "m.room.message", ghost, 1, `{"msgtype":"m.image","body":"secret","url":"mxc://s.test/a"}`))
		ch := a.Add(red)
		m := a.Messages()[0]
		if len(ch) != 1 || !m.Redacted || m.Body != "" || m.Media != nil {
			t.Fatalf("%s: %+v", name, m)
		}
	}
}

func TestPrunedEventsAreShownAsRedacted(t *testing.T) {
	m := Build(me, bridgedRoom(), []matrix.Event{ev("$1", "m.room.message", ghost, 1, `{}`)})[0]
	if !m.Redacted {
		t.Fatal("an event with no content was redacted by the homeserver")
	}
}

func TestEchoCarriesTheTransactionID(t *testing.T) {
	e := ev("$1", "m.room.message", me, 1, `{"msgtype":"m.text","body":"x"}`)
	e.Unsigned.TransactionID = "client-txn-1"
	if Build(me, bridgedRoom(), []matrix.Event{e})[0].TxnID != "client-txn-1" {
		t.Fatal("clients match their pending message by txn id")
	}
}

func TestAggregatorBoundsMemory(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	for i := 0; i < maxKept+50; i++ {
		a.Add(ev("$"+strings.Repeat("a", i%7)+string(rune('A'+i%26))+strings.Repeat("b", i/26), "m.room.message", ghost, int64(i), `{"msgtype":"m.text","body":"x"}`))
	}
	if len(a.Messages()) > maxKept {
		t.Fatalf("kept %d", len(a.Messages()))
	}
}

func TestIDsRoundTripAndRejectGarbage(t *testing.T) {
	if r, ok := RoomID(ChatID(room)); !ok || r != room {
		t.Fatal("chat id")
	}
	for _, bad := range []string{"", "!!!", ChatID("not-a-room"), "@@@"} {
		if _, ok := RoomID(bad); ok {
			t.Fatalf("%q accepted", bad)
		}
	}
	if _, ok := MXC(MediaToken("http://evil/x")); ok {
		t.Fatal("only mxc:// tokens may be resolved: anything else would make the gateway fetch arbitrary URLs")
	}
}

func TestTheBridgeBotIsNeverTheOtherPerson(t *testing.T) {
	const bot = "@telegrambot:s.test"
	r := NewRoomInfo(room)
	r.ApplyState([]matrix.Event{
		state("m.room.member", bot, `{"membership":"join","displayname":"Telegram bridge bot","avatar_url":"mxc://s.test/bot"}`),
		state("m.room.member", me, `{"membership":"join","displayname":"Me"}`),
		state("m.room.member", ghost, `{"membership":"join","displayname":"Alice"}`),
		state("m.bridge", "k", `{"bridgebot":"`+bot+`","protocol":{"id":"telegram"},"channel":{"id":"42"},"com.beeper.room_type.v2":"dm"}`),
	})
	r.Heroes = []string{bot, ghost}
	if got := r.Title(me); got != "Alice" {
		t.Fatalf("a chat must not be named after the bridge bot: %q", got)
	}
	// The ghost has no avatar here, so the only candidate with one is the bot: it must not be chosen.
	if got := r.PeerAvatar(me); got != "" {
		t.Fatalf("the bot's avatar must not stand for the other person: %q", got)
	}
}

// The declaration of mautrix-whatsapp (pkg/connector/capabilities.go), as the room
// event carries it: what a chat page must honour for a WhatsApp chat.
func TestWhatsAppsDeclaredFeaturesReachTheClient(t *testing.T) {
	r := NewRoomInfo(room)
	r.ApplyState([]matrix.Event{state("com.beeper.room_features", "", `{"id":"fi.mau.whatsapp.capabilities.2026_10_01",
	 "formatting":{"bold":2,"italic":2,"strikethrough":2,"inline_code":2,"inline_link":1,"underline":0},
	 "file":{"m.image":{"mime_types":{"image/jpeg":2,"image/png":1},"caption":2,"max_caption_length":65536,"max_size":2097152000},
	         "org.matrix.msc3245.voice":{"mime_types":{"audio/ogg; codecs=opus":2},"caption":-1,"max_size":2097152000},
	         "m.sticker":{"mime_types":{"image/webp":2},"max_size":2097152000}},
	 "max_text_length":65536,"location_message":2,"poll":2,"poll_end":0,"poll_hidden_votes":0,"poll_max_options":12,"poll_option_max_length":100,
	 "reply":2,"edit":2,"edit_max_age":900,"delete":2,"delete_max_age":172800,"reaction":2,"reaction_count":1,
	 "read_receipts":true,"typing_notifications":true,
	 "disappearing_timer":{"types":["after_send"],"timers":[86400000,604800000,7776000000]}}`)})
	c := r.Caps()
	if !c.Poll || c.PollEnd || c.PollHiddenVotes || c.PollMaxOptions != 12 || c.PollOptionMaxLength != 100 || !c.Location {
		t.Fatalf("polls and locations: %+v", c)
	}
	if c.ReactionLimit != 1 || !c.Reaction || c.EditMaxAge != 900 || c.DeleteMaxAge != 172800 || c.DeleteForMe {
		t.Fatalf("reactions, edit and delete windows: %+v", c)
	}
	if len(c.Disappearing) != 3 || c.Disappearing[0] != 86400000 {
		t.Fatalf("disappearing: %v", c.Disappearing)
	}
	if !c.Image || !c.Voice || !c.Sticker || c.Video || c.Gif || !c.Caption {
		t.Fatalf("file kinds: %+v", c)
	}
	want := []string{"bold", "inline_code", "inline_link", "italic", "strikethrough"}
	if !reflect.DeepEqual(c.Formatting, want) {
		t.Fatalf("formatting %v, want %v (underline is level 0: not supported)", c.Formatting, want)
	}
}

func TestRoomInfoRemembersWhenTheRoomWasMade(t *testing.T) {
	r := NewRoomInfo(room)
	r.ApplyState([]matrix.Event{{Type: "m.room.create", StateKey: ptrStr(""), Content: []byte(`{}`), OriginServerTS: 1700000000000}})
	r.ApplyState([]matrix.Event{{Type: "m.room.create", StateKey: ptrStr(""), Content: []byte(`{}`), OriginServerTS: 5}})
	if r.CreatedAt != 1700000000000 {
		t.Fatalf("the first is the room's creation: %d", r.CreatedAt)
	}
}

func ptrStr(s string) *string { return &s }

// The file kinds of mautrix-whatsapp (pkg/connector/capabilities.go) as its room event carries
// them, with ffmpeg present (the container's image has it).
const waFiles = `{"id":"fi.mau.whatsapp.capabilities.2026_10_01+ffmpeg","file":{
 "m.image":{"mime_types":{"image/jpeg":2,"image/png":1,"image/webp":1,"image/gif":1},"caption":2,"max_size":2097152000},
 "m.audio":{"mime_types":{"audio/mpeg":2,"audio/mp4":2,"audio/ogg":2,"audio/aac":2,"audio/amr":2},"caption":-1,"max_size":2097152000},
 "m.video":{"mime_types":{"video/mp4":2,"video/3gpp":2,"video/webm":1,"video/quicktime":1},"caption":2,"max_size":2097152000},
 "m.file":{"mime_types":{"*/*":2},"caption":2,"max_size":2097152000}}}`

func TestAFileGoesAsTheKindTheBridgeTakesItAs(t *testing.T) {
	r := NewRoomInfo(room)
	r.ApplyState([]matrix.Event{state("com.beeper.room_features", "", waFiles)})
	natural := func(mime string) string {
		switch {
		case strings.HasPrefix(mime, "image/"):
			return "m.image"
		case strings.HasPrefix(mime, "video/"):
			return "m.video"
		case strings.HasPrefix(mime, "audio/"):
			return "m.audio"
		}
		return "m.file"
	}
	for mime, want := range map[string]string{
		"image/jpeg":               "m.image",
		"image/png":                "m.image",
		"image/heic":               "m.file", // a phone's own photo format: not an image to WhatsApp, still a document
		"image/svg+xml":            "m.file",
		"video/mp4":                "m.video",
		"video/quicktime":          "m.video",
		"video/x-matroska":         "m.file",
		"audio/mpeg":               "m.audio",
		"audio/ogg; codecs=opus":   "m.audio", // the parameters are not part of the type the bridge lists
		"audio/wav":                "m.file",
		"application/pdf":          "m.file",
		"application/octet-stream": "m.file",
	} {
		kind, max, ok := r.FileKind(natural(mime), mime)
		if !ok || kind != want || max != 2097152000 {
			t.Errorf("%s: %q %d %v, want %s", mime, kind, max, ok, want)
		}
	}
}

func TestAFileTheRoomTakesInNoKindIsNotSent(t *testing.T) {
	// A bridge that takes pictures and nothing else.
	r := NewRoomInfo(room)
	r.ApplyState([]matrix.Event{state("com.beeper.room_features", "", `{"file":{"m.image":{"mime_types":{"image/*":2},"max_size":1000}}}`)})
	if kind, max, ok := r.FileKind("m.image", "image/png"); !ok || kind != "m.image" || max != 1000 {
		t.Fatalf("a picture: %q %d %v", kind, max, ok)
	}
	if _, _, ok := r.FileKind("m.file", "application/pdf"); ok {
		t.Fatal("a document went to a room that takes none")
	}
	// A type the bridge lists as refused (what it does without ffmpeg) is refused, not guessed at.
	r.ApplyState([]matrix.Event{state("com.beeper.room_features", "", `{"file":{"m.image":{"mime_types":{"image/gif":-2,"image/*":2}}}}`)})
	if _, _, ok := r.FileKind("m.image", "image/gif"); ok {
		t.Fatal("a refused type was sent")
	}
	// A room that declares nothing keeps the natural kind, as before.
	if kind, _, ok := NewRoomInfo(room).FileKind("m.video", "video/mp4"); !ok || kind != "m.video" {
		t.Fatalf("undeclared room: %q %v", kind, ok)
	}
}

// Keys a bridge adds that a client can draw are passed on; its debugging payload is not.
func TestNativeKeepsWhatAClientCanDrawAndDropsDebuggingPayloads(t *testing.T) {
	content := map[string]json.RawMessage{
		"external_url":                    json.RawMessage(`"https://www.instagram.com/p/abc/"`),
		"fi.mau.gmessages.raw_debug_data": json.RawMessage(`"AAAA"`),
		"com.beeper.action_message":       json.RawMessage(`{"type":"call","call_type":"voice"}`),
		"body":                            json.RawMessage(`"hi"`),
	}
	got := nativeOf(content)
	if _, ok := got["external_url"]; !ok {
		t.Fatalf("a shared post's address is kept: %v", got)
	}
	if _, ok := got["com.beeper.action_message"]; !ok {
		t.Fatalf("a call notice is kept: %v", got)
	}
	if _, ok := got["fi.mau.gmessages.raw_debug_data"]; ok {
		t.Fatalf("the raw debugging payload must not reach a client: %v", got)
	}
	if _, ok := got["body"]; ok {
		t.Fatalf("standard fields are not native: %v", got)
	}
}
