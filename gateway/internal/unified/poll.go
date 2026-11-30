package unified

import (
	"encoding/json"
	"sort"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
)

// Poll events as bridges send them (MSC3381). mautrix uses the unstable names;
// the stable ones are accepted for the day a bridge moves to them.
const (
	pollStartUnstable    = "org.matrix.msc3381.poll.start"
	pollStartStable      = "m.poll.start"
	pollResponseUnstable = "org.matrix.msc3381.poll.response"
	pollResponseStable   = "m.poll.response"
	pollEndUnstable      = "org.matrix.msc3381.poll.end"
	pollEndStable        = "m.poll.end"
)

// pollState is what an aggregator remembers of one poll to count it.
type pollState struct {
	answers   []string // ids, in order
	max       int
	disclosed bool
	ended     bool
	votes     map[string][]string // voter -> their latest valid answer ids
}

// startPoll turns a message into a poll if its content carries one. WhatsApp and
// Telegram send it as a text message with the poll in an extra key, or as a poll
// event when the bridge is set to; the content is the same either way.
func (a *Aggregator) startPoll(m *Message, raw map[string]json.RawMessage, sender string) {
	data := raw[pollStartUnstable]
	if len(data) == 0 {
		data = raw[pollStartStable]
	}
	if len(data) == 0 {
		return
	}
	var p struct {
		Kind          string          `json:"kind"`
		MaxSelections int             `json:"max_selections"`
		Question      json.RawMessage `json:"question"`
		Answers       []struct {
			ID    string          `json:"id"`
			Text  json.RawMessage `json:"org.matrix.msc1767.text"`
			MText json.RawMessage `json:"m.text"`
		} `json:"answers"`
	}
	if json.Unmarshal(data, &p) != nil || len(p.Answers) == 0 {
		return
	}
	st := &pollState{max: p.MaxSelections, disclosed: p.Kind != "org.matrix.msc3381.poll.undisclosed" && p.Kind != "m.undisclosed", votes: map[string][]string{}}
	if st.max <= 0 {
		st.max = 1
	}
	poll := &Poll{Question: textOf(p.Question), MaxSelections: st.max, Disclosed: st.disclosed}
	for _, ans := range p.Answers {
		text := textOf(ans.Text)
		if text == "" {
			text = textOf(ans.MText)
		}
		st.answers = append(st.answers, ans.ID)
		poll.Answers = append(poll.Answers, PollAnswer{ID: ans.ID, Text: text})
	}
	m.Kind, m.Poll = "poll", poll
	a.polls[m.ID] = st
}

// textOf reads a text as MSC1767 sends it: a string, {"org.matrix.msc1767.text": ...},
// or a list of {body}.
func textOf(raw json.RawMessage) string {
	if len(raw) == 0 {
		return ""
	}
	var s string
	if json.Unmarshal(raw, &s) == nil {
		return s
	}
	var parts []struct {
		Body string `json:"body"`
	}
	if json.Unmarshal(raw, &parts) == nil && len(parts) > 0 {
		return parts[0].Body
	}
	var obj map[string]json.RawMessage
	if json.Unmarshal(raw, &obj) == nil {
		for _, k := range []string{"org.matrix.msc1767.text", "m.text", "body"} {
			if t := textOf(obj[k]); t != "" {
				return t
			}
		}
	}
	return ""
}

func (a *Aggregator) pollResponse(ev matrix.Event) []Change {
	var c struct {
		Relates relation `json:"m.relates_to"`
		Resp    struct {
			Answers []string `json:"answers"`
		} `json:"org.matrix.msc3381.poll.response"`
		RespStable struct {
			Answers []string `json:"answers"`
		} `json:"m.poll.response"`
	}
	if json.Unmarshal(ev.Content, &c) != nil || c.Relates.EventID == "" {
		return nil
	}
	st, m := a.polls[c.Relates.EventID], a.msgs[c.Relates.EventID]
	if st == nil || m == nil || m.Poll == nil || st.ended {
		return nil
	}
	chosen := c.Resp.Answers
	if len(chosen) == 0 {
		chosen = c.RespStable.Answers
	}
	st.votes[ev.Sender] = validAnswers(st, chosen)
	a.recountPoll(m, st)
	return []Change{{Message: m}}
}

// validAnswers keeps the ids the poll has, each once. Too many choices make the
// whole vote invalid (MSC3381), which leaves the person with no vote.
func validAnswers(st *pollState, chosen []string) []string {
	known := map[string]bool{}
	for _, id := range st.answers {
		known[id] = true
	}
	seen := map[string]bool{}
	var out []string
	for _, id := range chosen {
		if known[id] && !seen[id] {
			seen[id] = true
			out = append(out, id)
		}
	}
	if len(out) > st.max {
		return nil
	}
	return out
}

func (a *Aggregator) pollEnd(ev matrix.Event) []Change {
	var c struct {
		Relates relation `json:"m.relates_to"`
	}
	if json.Unmarshal(ev.Content, &c) != nil || c.Relates.EventID == "" {
		return nil
	}
	st, m := a.polls[c.Relates.EventID], a.msgs[c.Relates.EventID]
	// Only the poll's author ends it here.
	if st == nil || m == nil || st.ended || a.senders[m.ID] != ev.Sender {
		return nil
	}
	st.ended = true
	a.recountPoll(m, st)
	return []Change{{Message: m}}
}

// recountPoll counts the latest valid vote of each person. An open undisclosed poll
// shows no counts (the person still sees their own choice).
func (a *Aggregator) recountPoll(m *Message, st *pollState) {
	counts := map[string]int{}
	voters := 0
	for _, ids := range st.votes {
		if len(ids) == 0 {
			continue
		}
		voters++
		for _, id := range ids {
			counts[id]++
		}
	}
	mine := map[string]bool{}
	for _, id := range st.votes[a.Me] {
		mine[id] = true
	}
	show := st.disclosed || st.ended
	for i := range m.Poll.Answers {
		id := m.Poll.Answers[i].ID
		m.Poll.Answers[i].Votes, m.Poll.Answers[i].Mine = 0, mine[id]
		if show {
			m.Poll.Answers[i].Votes = counts[id]
		}
	}
	m.Poll.Ended = st.ended
	m.Poll.Voters = 0
	if show {
		m.Poll.Voters = voters
	}
	_ = sort.Strings
}
