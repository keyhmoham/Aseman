package unified

import (
	"encoding/json"
	"fmt"
	"strings"
	"testing"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
)

// The content below is what the real converters send: WhatsApp's from
// mautrix-whatsapp pkg/msgconv/wa-poll.go (a text message with the poll in extra keys),
// Telegram's undisclosed kind from mautrix-telegram.
const waPoll = `{"msgtype":"m.text","body":"Lunch?\n\n1. Pizza\n\n2. Sushi\n\n\n(This message is a poll. Please open WhatsApp to vote.)",
 "format":"org.matrix.custom.html","formatted_body":"<p>Lunch?</p><ol><li>Pizza</li><li>Sushi</li></ol>",
 "fi.mau.whatsapp.poll":{"option_names":["Pizza","Sushi"],"selectable_options_count":1},
 "org.matrix.msc1767.message":[{"mimetype":"text/plain","body":"x"}],
 "org.matrix.msc3381.poll.start":{"kind":"org.matrix.msc3381.poll.disclosed","max_selections":1,
   "question":{"org.matrix.msc1767.text":"Lunch?"},
   "answers":[{"id":"aa","org.matrix.msc1767.text":"Pizza"},{"id":"bb","org.matrix.msc1767.text":"Sushi"}]}}`

func vote(id, sender string, ts int64, poll string, answers ...string) (string, string, string, int64, string) {
	q := make([]string, len(answers))
	for i, a := range answers {
		q[i] = fmt.Sprintf("%q", a)
	}
	return id, "org.matrix.msc3381.poll.response", sender, ts,
		fmt.Sprintf(`{"m.relates_to":{"rel_type":"m.reference","event_id":%q},"org.matrix.msc3381.poll.response":{"answers":[%s]}}`, poll, strings.Join(q, ","))
}

func TestAWhatsAppPollIsAPollWithItsNativeData(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	ch := a.Add(ev("$p", "m.room.message", ghost, 1, waPoll))
	if len(ch) != 1 {
		t.Fatalf("%v", ch)
	}
	m := ch[0].Message
	if m.Kind != "poll" || m.Poll == nil || m.Poll.Question != "Lunch?" || len(m.Poll.Answers) != 2 || m.Poll.Answers[1].Text != "Sushi" || !m.Poll.Disclosed || m.Poll.MaxSelections != 1 {
		t.Fatalf("%+v %+v", m, m.Poll)
	}
	if !strings.Contains(m.Body, "This message is a poll") {
		t.Fatalf("the fallback body stays for a client without polls: %q", m.Body)
	}
	if m.Html == "" || !strings.Contains(m.Html, "<ol>") {
		t.Fatalf("html: %q", m.Html)
	}
	if string(m.Native["fi.mau.whatsapp.poll"]) == "" {
		t.Fatalf("the network's own data is passed on: %v", m.Native)
	}
	if _, plumbing := m.Native["org.matrix.msc1767.message"]; plumbing {
		t.Fatal("the extensible-event duplicate of the body is not passed on")
	}
}

func TestPollVotesAreCountedFromEachPersonsLatestValidVote(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	a.Add(ev("$p", "m.room.message", ghost, 1, waPoll))
	add := func(id, typ, sender string, ts int64, content string) []Change {
		return a.Add(ev(id, typ, sender, ts, content))
	}
	add(vote("$v1", ghost, 2, "$p", "aa"))
	add(vote("$v2", me, 3, "$p", "aa"))
	ch := add(vote("$v3", ghost, 4, "$p", "bb")) // the ghost changes their mind
	if len(ch) != 1 {
		t.Fatalf("a vote updates the poll message: %v", ch)
	}
	p := ch[0].Message.Poll
	if p.Answers[0].Votes != 1 || p.Answers[1].Votes != 1 || p.Voters != 2 || !p.Answers[0].Mine || p.Answers[1].Mine {
		t.Fatalf("%+v", p)
	}
	// More choices than allowed, or choices the poll does not have, are no vote.
	add(vote("$v4", ghost, 5, "$p", "aa", "bb"))
	if p := a.msgs["$p"].Poll; p.Answers[1].Votes != 0 || p.Voters != 1 {
		t.Fatalf("an invalid vote leaves the person with none: %+v", p)
	}
	add(vote("$v5", ghost, 6, "$p", "zz"))
	if a.msgs["$p"].Poll.Voters != 1 {
		t.Fatalf("%+v", a.msgs["$p"].Poll)
	}
}

func TestOnlyTheAuthorEndsAPollAndLateVotesAreIgnored(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	a.Add(ev("$p", "m.room.message", ghost, 1, waPoll))
	a.Add(ev(vote("$v1", me, 2, "$p", "aa")))
	end := `{"m.relates_to":{"rel_type":"m.reference","event_id":"$p"},"org.matrix.msc3381.poll.end":{}}`
	if len(a.Add(ev("$e0", "org.matrix.msc3381.poll.end", me, 3, end))) != 0 || a.msgs["$p"].Poll.Ended {
		t.Fatal("someone other than the author ended the poll")
	}
	ch := a.Add(ev("$e1", "org.matrix.msc3381.poll.end", ghost, 4, end))
	if len(ch) != 1 || !ch[0].Message.Poll.Ended {
		t.Fatalf("%v", ch)
	}
	if len(a.Add(ev(vote("$v2", ghost, 5, "$p", "bb")))) != 0 || a.msgs["$p"].Poll.Voters != 1 {
		t.Fatal("a vote after the end counted")
	}
}

func TestAnUndisclosedPollHidesItsCountsUntilItEnds(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	start := strings.Replace(waPoll, "org.matrix.msc3381.poll.disclosed", "org.matrix.msc3381.poll.undisclosed", 1)
	a.Add(ev("$p", "m.room.message", ghost, 1, start))
	a.Add(ev(vote("$v1", me, 2, "$p", "bb")))
	a.Add(ev(vote("$v2", ghost, 3, "$p", "bb")))
	p := a.msgs["$p"].Poll
	if p.Disclosed || p.Voters != 0 || p.Answers[1].Votes != 0 || !p.Answers[1].Mine {
		t.Fatalf("counts are hidden, the person's own choice is not: %+v", p)
	}
	a.Add(ev("$e", "org.matrix.msc3381.poll.end", ghost, 4, `{"m.relates_to":{"rel_type":"m.reference","event_id":"$p"}}`))
	if p := a.msgs["$p"].Poll; p.Answers[1].Votes != 2 || p.Voters != 2 {
		t.Fatalf("the result shows once it has ended: %+v", p)
	}
}

func TestAPollSentAsAPollEventIsTheSameAsOneInATextMessage(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	ch := a.Add(ev("$p", "org.matrix.msc3381.poll.start", ghost, 1, waPoll))
	if len(ch) != 1 || ch[0].Message.Poll == nil || ch[0].Message.Kind != "poll" {
		t.Fatalf("%v", ch)
	}
}

func TestVotesForAPollThatIsNotKnownAreIgnored(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	if len(a.Add(ev(vote("$v", ghost, 2, "$nope", "aa")))) != 0 {
		t.Fatal("a vote for a poll we do not have changed something")
	}
}

func TestNativeKeysAreFilteredByNamespaceAndSize(t *testing.T) {
	huge := strings.Repeat("x", maxNativeValue+10)
	a := NewAggregator(me, bridgedRoom())
	ch := a.Add(ev("$m", "m.room.message", ghost, 1, `{"msgtype":"m.text","body":"hi",
	  "fi.mau.telegram.spoiler":true,"com.beeper.linkpreviews":[{"matched_url":"https://x.test","og:title":"X"}],
	  "org.matrix.msc3488.location":{"uri":"geo:1,2"},"fi.mau.double_puppet_source":"x","some.other.key":1,
	  "fi.mau.big":"`+huge+`"}`))
	n := ch[0].Message.Native
	for _, want := range []string{"fi.mau.telegram.spoiler", "com.beeper.linkpreviews", "org.matrix.msc3488.location"} {
		if _, ok := n[want]; !ok {
			t.Errorf("missing %s in %v", want, n)
		}
	}
	for _, not := range []string{"fi.mau.double_puppet_source", "some.other.key", "fi.mau.big", "body", "msgtype"} {
		if _, ok := n[not]; ok {
			t.Errorf("%s must not be passed on", not)
		}
	}
}

func TestReactionsSayWhoReacted(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	a.Add(ev("$m", "m.room.message", ghost, 1, `{"msgtype":"m.text","body":"hi"}`))
	a.Add(ev("$r1", "m.reaction", me, 2, `{"m.relates_to":{"rel_type":"m.annotation","event_id":"$m","key":"👍"}}`))
	ch := a.Add(ev("$r2", "m.reaction", ghost, 3, `{"m.relates_to":{"rel_type":"m.annotation","event_id":"$m","key":"👍"}}`))
	r := ch[0].Message.Reactions[0]
	if r.Count != 2 || len(r.By) != 2 || r.By[0] != "Alice" || r.By[1] != "Me" {
		t.Fatalf("%+v", r)
	}
}

func TestFormattedTextIsCarriedAndEditsReplaceIt(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	a.Add(ev("$m", "m.room.message", ghost, 1, `{"msgtype":"m.text","body":"a b","format":"org.matrix.custom.html","formatted_body":"<b>a</b> b"}`))
	if a.msgs["$m"].Html != "<b>a</b> b" {
		t.Fatalf("%q", a.msgs["$m"].Html)
	}
	a.Add(ev("$e", "m.room.message", ghost, 2, `{"msgtype":"m.text","body":"* c","m.new_content":{"msgtype":"m.text","body":"c"},"m.relates_to":{"rel_type":"m.replace","event_id":"$m"}}`))
	if m := a.msgs["$m"]; m.Body != "c" || m.Html != "" || !m.Edited {
		t.Fatalf("%+v", m)
	}
}

func TestInfoFlagsAndLinkPreviewsAreSafeForAClient(t *testing.T) {
	a := NewAggregator(me, bridgedRoom())
	ch := a.Add(ev("$m", "m.room.message", ghost, 1, `{"msgtype":"m.video","body":"v","url":"mxc://s.test/v",
	  "info":{"mimetype":"video/mp4","fi.mau.telegram.spoiler":true,"fi.mau.telegram.round_message":true,"w":240},
	  "com.beeper.linkpreviews":[{"matched_url":"https://x.test","og:title":"X","og:image":"mxc://s.test/img","beeper:image:encryption":{"key":"secret"}},
	                             {"matched_url":"https://y.test","og:image":"https://tracker.example/pixel.png"}]}`))
	n := ch[0].Message.Native
	var info map[string]any
	if err := json.Unmarshal(n["info"], &info); err != nil || info["fi.mau.telegram.spoiler"] != true || info["fi.mau.telegram.round_message"] != true || info["w"] != nil {
		t.Fatalf("only the network's own info flags are passed on: %s %v", n["info"], err)
	}
	var lp []map[string]any
	if err := json.Unmarshal(n["com.beeper.linkpreviews"], &lp); err != nil || len(lp) != 2 {
		t.Fatalf("%s", n["com.beeper.linkpreviews"])
	}
	if img, _ := lp[0]["og:image"].(string); !strings.HasPrefix(img, "media/") || strings.Contains(img, "mxc") {
		t.Fatalf("an mxc address must become a gateway media path: %v", lp[0])
	}
	if _, leaked := lp[0]["beeper:image:encryption"]; leaked {
		t.Fatal("an encryption key was passed on")
	}
	if _, third := lp[1]["og:image"]; third {
		t.Fatalf("an image on someone else's server would make the client fetch it: %v", lp[1])
	}
}

// History is read with a type filter. A poll the person sent (and every vote, from anyone) is
// an event of its own type: when the filter leaves one out, the poll shows live and is gone the
// next time the chat is read. Every type the aggregator folds in must be asked for.
func TestHistoryAsksForEveryEventTypeTheAggregatorUnderstands(t *testing.T) {
	var f struct {
		Types []string `json:"types"`
	}
	if err := json.Unmarshal([]byte(matrix.HistoryFilter), &f); err != nil {
		t.Fatal(err)
	}
	asked := map[string]bool{}
	for _, typ := range f.Types {
		asked[typ] = true
	}
	for _, typ := range []string{
		"m.room.message", "m.sticker", "m.room.encrypted", "m.reaction", "m.room.redaction",
		pollStartUnstable, pollStartStable, pollResponseUnstable, pollResponseStable, pollEndUnstable, pollEndStable,
	} {
		if !asked[typ] {
			t.Errorf("history does not ask for %s", typ)
		}
	}
}
