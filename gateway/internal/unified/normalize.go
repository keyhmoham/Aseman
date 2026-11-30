package unified

import (
	"encoding/json"
	"sort"
	"strings"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
)

// maxKept bounds how many messages an Aggregator remembers per room.
const maxKept = 300

type relation struct {
	RelType   string `json:"rel_type"`
	EventID   string `json:"event_id"`
	Key       string `json:"key"`
	InReplyTo struct {
		EventID string `json:"event_id"`
	} `json:"m.in_reply_to"`
}

type msgContent struct {
	MsgType string `json:"msgtype"`
	Body    string `json:"body"`
	Format  string `json:"format"`
	// FormattedBody is HTML when Format says so.
	FormattedBody string `json:"formatted_body"`
	URL           string `json:"url"`
	FileName      string `json:"filename"`
	GeoURI        string `json:"geo_uri"`
	Info          struct {
		MimeType string `json:"mimetype"`
		Size     int64  `json:"size"`
		W        int    `json:"w"`
		H        int    `json:"h"`
		Duration int64  `json:"duration"`
	} `json:"info"`
	Relates    *relation   `json:"m.relates_to"`
	NewContent *msgContent `json:"m.new_content"`
	// MSC3245 voice message marker.
	Voice json.RawMessage `json:"org.matrix.msc3245.voice"`
}

type reactionRef struct{ target, key, sender string }

// Change says what an event did.
type Change struct {
	Message *Message
	New     bool // false: an existing message was updated
}

// Aggregator folds a room's events into unified messages, applying edits,
// reactions and redactions to the messages they refer to.
type Aggregator struct {
	Me   string
	Room *RoomInfo
	// ChatID is the unified id of the room.
	ChatID string

	msgs      map[string]*Message
	order     []string
	senders   map[string]string // message id -> sender mxid (edits must come from the author)
	reactions map[string]reactionRef
	polls     map[string]*pollState
}

// NewAggregator starts an empty aggregator for a room.
func NewAggregator(me string, room *RoomInfo) *Aggregator {
	return &Aggregator{Me: me, Room: room, ChatID: ChatID(room.RoomID),
		msgs: map[string]*Message{}, senders: map[string]string{}, reactions: map[string]reactionRef{}, polls: map[string]*pollState{}}
}

func localpart(mxid string) string {
	s := strings.TrimPrefix(mxid, "@")
	if i := strings.IndexByte(s, ':'); i >= 0 {
		s = s[:i]
	}
	return s
}

func (a *Aggregator) sender(mxid string) Sender {
	s := Sender{ID: mxid, Me: mxid == a.Me, Name: localpart(mxid)}
	if m, ok := a.Room.Members[mxid]; ok {
		if m.Name != "" {
			s.Name = m.Name
		}
		if m.Avatar != "" {
			s.Avatar = "media/" + MediaToken(m.Avatar)
		}
	}
	return s
}

var kinds = map[string]string{
	"m.text": "text", "m.notice": "notice", "m.emote": "emote", "m.image": "image", "m.video": "video",
	"m.audio": "audio", "m.file": "file", "m.location": "location", "m.sticker": "sticker",
}

// fill sets the content fields of m from c.
func fill(m *Message, c *msgContent, evType string) {
	kind, ok := kinds[c.MsgType]
	if evType == "m.sticker" {
		kind, ok = "sticker", true
	}
	if !ok {
		kind = "text"
	}
	m.Kind, m.Body, m.Media, m.Location = kind, c.Body, nil, ""
	if c.URL != "" {
		media := &Media{URL: "media/" + MediaToken(c.URL), Mime: c.Info.MimeType, Size: c.Info.Size,
			Width: c.Info.W, Height: c.Info.H, Duration: c.Info.Duration, Name: c.FileName}
		if media.Name == "" && kind != "text" {
			media.Name = c.Body
		}
		if len(c.Voice) > 0 && string(c.Voice) != "null" {
			media.Voice = true
		}
		m.Media = media
	}
	if kind == "location" {
		m.Location = strings.TrimPrefix(c.GeoURI, "geo:")
	}
}

// Add folds one event in and returns the messages it created or changed.
func (a *Aggregator) Add(ev matrix.Event) []Change {
	switch ev.Type {
	case "m.room.message", "m.sticker", pollStartUnstable, pollStartStable:
		return a.addMessage(ev)
	case pollResponseUnstable, pollResponseStable:
		return a.pollResponse(ev)
	case pollEndUnstable, pollEndStable:
		return a.pollEnd(ev)
	case "m.reaction":
		return a.addReaction(ev)
	case "m.room.redaction":
		return a.redact(ev)
	}
	return nil
}

func (a *Aggregator) addMessage(ev matrix.Event) []Change {
	var c msgContent
	if json.Unmarshal(ev.Content, &c) != nil {
		return nil
	}
	if c.Relates != nil && c.Relates.RelType == "m.replace" {
		return a.edit(ev, &c)
	}
	if _, seen := a.msgs[ev.EventID]; seen {
		return nil
	}
	m := &Message{ID: ev.EventID, ChatID: a.ChatID, Sender: a.sender(ev.Sender), TS: ev.OriginServerTS, TxnID: ev.Unsigned.TransactionID}
	var raw map[string]json.RawMessage
	_ = json.Unmarshal(ev.Content, &raw)
	if c.MsgType == "" && ev.Type == "m.room.message" {
		// A pruned (redacted) event keeps no content at all.
		m.Kind, m.Redacted = "text", true
	} else {
		fill(m, &c, ev.Type)
		m.Native = nativeOf(raw)
		if c.Format == "org.matrix.custom.html" {
			m.Html = c.FormattedBody
		}
		a.startPoll(m, raw, ev.Sender)
	}
	if r := c.Relates; r != nil {
		switch r.RelType {
		case "m.thread":
			m.Thread = r.EventID
		}
		if r.InReplyTo.EventID != "" {
			m.ReplyTo = r.InReplyTo.EventID
		}
	}
	a.msgs[m.ID], a.senders[m.ID] = m, ev.Sender
	a.order = append(a.order, m.ID)
	a.trim()
	return []Change{{Message: m, New: true}}
}

func (a *Aggregator) edit(ev matrix.Event, c *msgContent) []Change {
	target := a.msgs[c.Relates.EventID]
	// Only the author may edit a message; anything else is ignored.
	if target == nil || target.Redacted || a.senders[target.ID] != ev.Sender {
		return nil
	}
	next := c.NewContent
	if next == nil {
		next = c
	}
	fill(target, next, "m.room.message")
	target.Html = ""
	if next.Format == "org.matrix.custom.html" {
		target.Html = next.FormattedBody
	}
	target.Edited = true
	return []Change{{Message: target}}
}

func (a *Aggregator) addReaction(ev matrix.Event) []Change {
	var c struct {
		Relates relation `json:"m.relates_to"`
	}
	if json.Unmarshal(ev.Content, &c) != nil || c.Relates.RelType != "m.annotation" || c.Relates.Key == "" {
		return nil
	}
	target := a.msgs[c.Relates.EventID]
	if target == nil {
		return nil
	}
	if _, dup := a.reactions[ev.EventID]; dup {
		return nil
	}
	a.reactions[ev.EventID] = reactionRef{target: target.ID, key: c.Relates.Key, sender: ev.Sender}
	a.recount(target)
	return []Change{{Message: target}}
}

func (a *Aggregator) redact(ev matrix.Event) []Change {
	id := ev.Redacts
	if id == "" {
		var c struct {
			Redacts string `json:"redacts"`
		}
		_ = json.Unmarshal(ev.Content, &c)
		id = c.Redacts
	}
	if id == "" {
		return nil
	}
	if ref, ok := a.reactions[id]; ok {
		delete(a.reactions, id)
		if t := a.msgs[ref.target]; t != nil {
			a.recount(t)
			return []Change{{Message: t}}
		}
		return nil
	}
	m := a.msgs[id]
	if m == nil || m.Redacted {
		return nil
	}
	m.Redacted, m.Body, m.Media, m.Location, m.Reactions = true, "", nil, "", nil
	return []Change{{Message: m}}
}

// MyReaction finds the event id of the caller's own reaction with this key on
// a message, so it can be retracted.
func (a *Aggregator) MyReaction(target, key string) (string, bool) {
	for id, r := range a.reactions {
		if r.target == target && r.key == key && r.sender == a.Me {
			return id, true
		}
	}
	return "", false
}

// Message returns one kept message.
func (a *Aggregator) Message(id string) (*Message, bool) {
	m, ok := a.msgs[id]
	return m, ok
}

// recount rebuilds a message's reaction summary.
func (a *Aggregator) recount(m *Message) {
	counts, mine := map[string]int{}, map[string]bool{}
	seen := map[reactionRef]bool{}
	for _, r := range a.reactions {
		if r.target != m.ID || seen[r] {
			continue // one person reacting twice with the same emoji counts once
		}
		seen[r] = true
		counts[r.key]++
		if r.sender == a.Me {
			mine[r.key] = true
		}
	}
	by := map[string][]string{}
	for _, r := range a.reactions {
		if r.target == m.ID && len(by[r.key]) < 20 {
			by[r.key] = append(by[r.key], a.sender(r.sender).Name)
		}
	}
	for _, names := range by {
		sort.Strings(names)
	}
	m.Reactions = nil
	for key, n := range counts {
		m.Reactions = append(m.Reactions, Reaction{Key: key, Count: n, Mine: mine[key], By: by[key]})
	}
	sort.Slice(m.Reactions, func(i, j int) bool {
		if m.Reactions[i].Count != m.Reactions[j].Count {
			return m.Reactions[i].Count > m.Reactions[j].Count
		}
		return m.Reactions[i].Key < m.Reactions[j].Key
	})
}

func (a *Aggregator) trim() {
	for len(a.order) > maxKept {
		old := a.order[0]
		a.order = a.order[1:]
		delete(a.msgs, old)
		delete(a.senders, old)
		delete(a.polls, old)
		for id, r := range a.reactions {
			if r.target == old {
				delete(a.reactions, id)
			}
		}
	}
}

// Messages returns what is kept, oldest first.
func (a *Aggregator) Messages() []*Message {
	out := make([]*Message, 0, len(a.order))
	for _, id := range a.order {
		out = append(out, a.msgs[id])
	}
	return out
}

// Last is the newest message that is not an edit or a reaction.
func (a *Aggregator) Last() *Message {
	for i := len(a.order) - 1; i >= 0; i-- {
		if m := a.msgs[a.order[i]]; m != nil {
			return m
		}
	}
	return nil
}

// Build folds a batch of events (any order) and returns the messages, oldest first.
func Build(me string, room *RoomInfo, events []matrix.Event) []*Message {
	sorted := append([]matrix.Event(nil), events...)
	sort.SliceStable(sorted, func(i, j int) bool { return sorted[i].OriginServerTS < sorted[j].OriginServerTS })
	a := NewAggregator(me, room)
	for _, e := range sorted {
		a.Add(e)
	}
	return a.Messages()
}
