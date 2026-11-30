package unified

import (
	"encoding/json"
	"sort"
	"strings"
)

// Adminship is the Matrix power level from which a member is shown as an admin. Bridges
// map a network's admin role to 50 (Signal's moderatorPL, WhatsApp and Telegram admins) or
// above (a group's creator), so "50 or more" is "admin" on every network.
const Adminship = 50

// PowerLevels is a room's m.room.power_levels with the spec's defaults filled in.
type PowerLevels struct {
	Users         map[string]int
	UsersDefault  int
	Kick          int
	Ban           int
	Invite        int
	StateDefault  int
	EventsDefault int
	Events        map[string]int
}

// ParsePowerLevels reads the event's content. A missing or broken one gives the defaults the
// Matrix spec states (users 0, invite 0, kick 50, ban 50, state 50, events 0).
func ParsePowerLevels(raw []byte) PowerLevels {
	pl := PowerLevels{Users: map[string]int{}, Events: map[string]int{}, Kick: 50, Ban: 50, StateDefault: 50}
	var c struct {
		Users         map[string]json.Number `json:"users"`
		Events        map[string]json.Number `json:"events"`
		UsersDefault  *json.Number           `json:"users_default"`
		Kick          *json.Number           `json:"kick"`
		Ban           *json.Number           `json:"ban"`
		Invite        *json.Number           `json:"invite"`
		StateDefault  *json.Number           `json:"state_default"`
		EventsDefault *json.Number           `json:"events_default"`
	}
	if len(raw) == 0 || json.Unmarshal(raw, &c) != nil {
		return pl
	}
	num := func(n json.Number) (int, bool) {
		if v, err := n.Int64(); err == nil {
			return int(v), true
		}
		// A level some servers send as a string or a float.
		if f, err := n.Float64(); err == nil {
			return int(f), true
		}
		return 0, false
	}
	set := func(dst *int, n *json.Number) {
		if n == nil {
			return
		}
		if v, ok := num(*n); ok {
			*dst = v
		}
	}
	set(&pl.UsersDefault, c.UsersDefault)
	set(&pl.Kick, c.Kick)
	set(&pl.Ban, c.Ban)
	set(&pl.Invite, c.Invite)
	set(&pl.StateDefault, c.StateDefault)
	set(&pl.EventsDefault, c.EventsDefault)
	for k, v := range c.Users {
		if n, ok := num(v); ok {
			pl.Users[k] = n
		}
	}
	for k, v := range c.Events {
		if n, ok := num(v); ok {
			pl.Events[k] = n
		}
	}
	return pl
}

// Level is a user's power level.
func (p PowerLevels) Level(user string) int {
	if v, ok := p.Users[user]; ok {
		return v
	}
	return p.UsersDefault
}

// CanSetState says whether the user may write the room's state event of this type.
func (p PowerLevels) CanSetState(user, eventType string) bool {
	need, ok := p.Events[eventType]
	if !ok {
		need = p.StateDefault
	}
	return p.Level(user) >= need
}

// GroupCan is what a person may do to a group in Matrix terms (their power level against what the
// room asks). Whether the network's bridge takes the change is a separate question the API answers.
type GroupCan struct {
	Rename bool `json:"rename"`
	Topic  bool `json:"topic"`
	Avatar bool `json:"avatar"`
	Invite bool `json:"invite"`
	// Kick: may remove someone of a lower level than their own.
	Kick bool `json:"kick"`
	// Roles: may change who is an admin.
	Roles bool `json:"roles"`
}

// Can works out what me may do.
func (p PowerLevels) Can(me string) GroupCan {
	lvl := p.Level(me)
	return GroupCan{
		Rename: p.CanSetState(me, "m.room.name"),
		Topic:  p.CanSetState(me, "m.room.topic"),
		Avatar: p.CanSetState(me, "m.room.avatar"),
		Invite: lvl >= p.Invite,
		Kick:   lvl >= p.Kick,
		Roles:  p.CanSetState(me, "m.room.power_levels"),
	}
}

// GroupMember is one person of a group.
type GroupMember struct {
	// ID is the member's Matrix id. Clients treat it as opaque and hand it back.
	ID     string `json:"id"`
	Name   string `json:"name"`
	Avatar string `json:"avatar,omitempty"`
	Me     bool   `json:"me,omitempty"`
	// Role is "admin" or "member".
	Role  string `json:"role"`
	Level int    `json:"level"`
	// Pending: invited, not joined yet.
	Pending bool `json:"pending,omitempty"`
	// CanRemove and CanSetRole: this member may be removed / have their role changed by the person.
	CanRemove  bool `json:"can_remove,omitempty"`
	CanSetRole bool `json:"can_set_role,omitempty"`
}

// MemberEvent is the part of an m.room.member event a group list needs.
type MemberEvent struct {
	UserID     string
	Membership string
	Name       string
	Avatar     string
}

// GroupMembers builds the member list: admins first, then by name; the person themself is
// first among equals. Members of other kinds than join and invite are left out, and so is the
// bridge's own bot, which is no one's contact.
func GroupMembers(events []MemberEvent, pl PowerLevels, me, bridgeBot string) []GroupMember {
	mine := pl.Level(me)
	out := make([]GroupMember, 0, len(events))
	for _, e := range events {
		if e.Membership != "join" && e.Membership != "invite" {
			continue
		}
		if e.UserID == bridgeBot && bridgeBot != "" {
			continue
		}
		lvl := pl.Level(e.UserID)
		name := e.Name
		if name == "" {
			name = strings.TrimPrefix(strings.SplitN(e.UserID, ":", 2)[0], "@")
		}
		m := GroupMember{ID: e.UserID, Name: name, Me: e.UserID == me, Level: lvl, Role: "member", Pending: e.Membership == "invite"}
		if lvl >= Adminship {
			m.Role = "admin"
		}
		if e.Avatar != "" {
			m.Avatar = "media/" + MediaToken(e.Avatar)
		}
		// May only act on someone below their own level, never on themself (they leave instead).
		if !m.Me {
			m.CanRemove = mine >= pl.Kick && mine > lvl
			m.CanSetRole = pl.CanSetState(me, "m.room.power_levels") && mine > lvl
		}
		out = append(out, m)
	}
	sort.SliceStable(out, func(i, j int) bool {
		a, b := out[i], out[j]
		if a.Pending != b.Pending {
			return !a.Pending
		}
		if (a.Role == "admin") != (b.Role == "admin") {
			return a.Role == "admin"
		}
		if a.Me != b.Me {
			return a.Me
		}
		return strings.ToLower(a.Name) < strings.ToLower(b.Name)
	})
	return out
}

// GroupInfo is one group as the group page shows it.
type GroupInfo struct {
	ChatID  string        `json:"chat_id"`
	Name    string        `json:"name"`
	Topic   string        `json:"topic,omitempty"`
	Avatar  string        `json:"avatar,omitempty"`
	Kind    Kind          `json:"kind"`
	Members []GroupMember `json:"members"`
	// Can is the person's power in the room; the API narrows it by what the network takes.
	Can GroupCan `json:"can"`
	// Level is the person's own power level.
	Level int `json:"level"`
}
