package hub

import (
	"errors"
	"strings"
	"testing"

	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// What WhatsApp declares (see unified's test of its real feature declaration).
var waCaps = unified.Caps{Poll: true, PollMaxOptions: 12, PollOptionMaxLength: 100}

func TestAPollIsOnlySentWhereTheBridgeSaysItTakesPolls(t *testing.T) {
	req := PollReq{Question: "Lunch?", Answers: []string{"Pizza", "Sushi"}}
	for name, tc := range map[string]struct {
		declared bool
		caps     unified.Caps
	}{"a room that declares nothing": {false, unified.Caps{}}, "a room that declares no polls": {true, unified.Caps{Reply: true}}} {
		if _, err := pollStartContent(tc.declared, tc.caps, req); !errors.Is(err, ErrNotAllowed) {
			t.Errorf("%s: %v", name, err)
		}
	}
	c, err := pollStartContent(true, waCaps, req)
	if err != nil {
		t.Fatal(err)
	}
	start := c["org.matrix.msc3381.poll.start"].(map[string]any)
	if start["kind"] != "org.matrix.msc3381.poll.disclosed" || start["max_selections"] != 1 || len(start["answers"].([]map[string]any)) != 2 {
		t.Fatalf("%v", c)
	}
	ids := map[any]bool{}
	for _, a := range start["answers"].([]map[string]any) {
		if a["id"] == "" || ids[a["id"]] {
			t.Fatalf("every option needs its own id: %v", start["answers"])
		}
		ids[a["id"]] = true
	}
}

func TestPollLimitsAreTheBridgesNotOurs(t *testing.T) {
	many := make([]string, 13)
	for i := range many {
		many[i] = strings.Repeat("x", i+1)
	}
	for name, req := range map[string]PollReq{
		"no question":    {Answers: []string{"a", "b"}},
		"one option":     {Question: "q", Answers: []string{"a"}},
		"13 options":     {Question: "q", Answers: many},
		"the same twice": {Question: "q", Answers: []string{"Yes", "yes"}},
		"hidden results": {Question: "q", Answers: []string{"a", "b"}, Hidden: true},
	} {
		if _, err := pollStartContent(true, waCaps, req); err == nil {
			t.Errorf("%s: accepted", name)
		}
	}
	if _, err := pollStartContent(true, waCaps, PollReq{Question: "q", Answers: []string{strings.Repeat("a", 101), "b"}}); !errors.Is(err, ErrTooLong) {
		t.Errorf("an option over the bridge's length: %v", err)
	}
	// A bridge that takes only multiple choice makes it so.
	multi := unified.Caps{Poll: true, PollMultipleOnly: true}
	c, err := pollStartContent(true, multi, PollReq{Question: "q", Answers: []string{"a", "b", "c"}})
	if err != nil || c["org.matrix.msc3381.poll.start"].(map[string]any)["max_selections"] != 3 {
		t.Fatalf("%v %v", c, err)
	}
	hidden := unified.Caps{Poll: true, PollHiddenVotes: true}
	c, err = pollStartContent(true, hidden, PollReq{Question: "q", Answers: []string{"a", "b"}, Hidden: true})
	if err != nil || c["org.matrix.msc3381.poll.start"].(map[string]any)["kind"] != "org.matrix.msc3381.poll.undisclosed" {
		t.Fatalf("%v %v", c, err)
	}
}

func poll(max int, ended bool) *unified.Message {
	return &unified.Message{ID: "$p", Kind: "poll", Poll: &unified.Poll{MaxSelections: max, Ended: ended,
		Answers: []unified.PollAnswer{{ID: "a"}, {ID: "b"}, {ID: "c"}}}}
}

func TestAVoteIsCheckedAgainstThePoll(t *testing.T) {
	c, err := voteContent(poll(1, false), "$p", []string{"b"})
	if err != nil {
		t.Fatal(err)
	}
	if c["m.relates_to"].(map[string]any)["event_id"] != "$p" || c["m.relates_to"].(map[string]any)["rel_type"] != "m.reference" {
		t.Fatalf("%v", c)
	}
	if got := c["org.matrix.msc3381.poll.response"].(map[string]any)["answers"].([]string); len(got) != 1 || got[0] != "b" {
		t.Fatalf("%v", c)
	}
	if c, err = voteContent(poll(1, false), "$p", nil); err != nil || len(c["org.matrix.msc3381.poll.response"].(map[string]any)["answers"].([]string)) != 0 {
		t.Fatalf("no answers takes a vote back: %v %v", c, err)
	}
	for name, tc := range map[string]struct {
		m       *unified.Message
		answers []string
	}{
		"not a poll":        {&unified.Message{ID: "$p"}, []string{"a"}},
		"no such message":   {nil, []string{"a"}},
		"an ended poll":     {poll(1, true), []string{"a"}},
		"too many":          {poll(1, false), []string{"a", "b"}},
		"an unknown option": {poll(2, false), []string{"zz"}},
		"the same twice":    {poll(2, false), []string{"a", "a"}},
	} {
		if _, err := voteContent(tc.m, "$p", tc.answers); err == nil {
			t.Errorf("%s: accepted", name)
		}
	}
	if c, err := voteContent(poll(2, false), "$p", []string{"a", "c"}); err != nil || len(c["org.matrix.msc3381.poll.response"].(map[string]any)["answers"].([]string)) != 2 {
		t.Fatalf("a multiple choice vote: %v %v", c, err)
	}
}
