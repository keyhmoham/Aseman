package unified

import (
	"encoding/json"
	"sort"
	"strings"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
)

// Member is a person (or a bridge ghost) in a room.
type Member struct {
	Name   string
	Avatar string // mxc://
}

// RoomInfo is what the gateway knows about one room, rebuilt from its state.
type RoomInfo struct {
	RoomID    string
	Name      string
	Topic     string
	Avatar    string // mxc://
	Platform  string // bridge protocol id; "" for a room no bridge made
	RemoteID  string
	LoginID   string
	Workspace string
	RoomType  string // "", dm, group_dm, space
	// BridgeBot is the bridge's own user: a member of the room, never a person.
	BridgeBot string
	Request   bool
	Blocked   bool
	Features  *features
	Members   map[string]Member
	Joined    int
	Invited   int
	Heroes    []string
}

// Bridged reports whether a bridge owns the room: only those are shown.
func (r *RoomInfo) Bridged() bool { return r.Platform != "" }

func NewRoomInfo(id string) *RoomInfo { return &RoomInfo{RoomID: id, Members: map[string]Member{}} }

type features struct {
	Reply        int  `json:"reply"`
	Edit         int  `json:"edit"`
	EditMaxCount int  `json:"edit_max_count"`
	EditMaxAge   int  `json:"edit_max_age"`
	Delete       int  `json:"delete"`
	Reaction     int  `json:"reaction"`
	Thread       int  `json:"thread"`
	MaxText      int  `json:"max_text_length"`
	ReadReceipts bool `json:"read_receipts"`
	Typing       bool `json:"typing_notifications"`
	File         map[string]struct {
		MimeTypes map[string]int `json:"mime_types"`
		MaxSize   int64          `json:"max_size"`
	} `json:"file"`
}

type bridgeContent struct {
	BridgeBot string `json:"bridgebot"`
	Protocol  struct {
		ID string `json:"id"`
	} `json:"protocol"`
	Network *struct {
		DisplayName string `json:"displayname"`
	} `json:"network"`
	Channel struct {
		ID             string `json:"id"`
		Receiver       string `json:"fi.mau.receiver"`
		MessageRequest bool   `json:"com.beeper.message_request"`
		UserBlocked    bool   `json:"com.beeper.user_blocked"`
	} `json:"channel"`
	RoomTypeV2 string `json:"com.beeper.room_type.v2"`
}

// ApplyState folds state events into the room.
func (r *RoomInfo) ApplyState(events []matrix.Event) {
	for i := range events {
		e := &events[i]
		if e.StateKey == nil {
			continue
		}
		var c map[string]json.RawMessage
		if json.Unmarshal(e.Content, &c) != nil {
			continue
		}
		str := func(k string) string {
			var s string
			_ = json.Unmarshal(c[k], &s)
			return s
		}
		switch e.Type {
		case "m.room.name":
			r.Name = str("name")
		case "m.room.topic":
			r.Topic = str("topic")
		case "m.room.avatar":
			r.Avatar = str("url")
		case "m.room.member":
			if str("membership") == "join" {
				r.Members[*e.StateKey] = Member{Name: str("displayname"), Avatar: str("avatar_url")}
			} else {
				delete(r.Members, *e.StateKey)
			}
		case "m.bridge", "uk.half-shot.bridge":
			var b bridgeContent
			if json.Unmarshal(e.Content, &b) != nil || b.Protocol.ID == "" {
				continue
			}
			r.Platform, r.RemoteID, r.LoginID = b.Protocol.ID, b.Channel.ID, b.Channel.Receiver
			r.BridgeBot = b.BridgeBot
			r.RoomType, r.Request, r.Blocked = b.RoomTypeV2, b.Channel.MessageRequest, b.Channel.UserBlocked
			if b.Network != nil {
				r.Workspace = b.Network.DisplayName
			}
		case "com.beeper.room_features":
			var f features
			if json.Unmarshal(e.Content, &f) == nil {
				r.Features = &f
			}
		}
	}
}

// Kind classifies the room.
func (r *RoomInfo) Kind() Kind {
	switch r.RoomType {
	case "dm":
		return KindDM
	case "group_dm":
		return KindGroup
	}
	return KindChannel
}

// Title is what the chat is called. A one-to-one chat made by a bridge often
// has no name of its own, so it is named after the other person.
func (r *RoomInfo) Title(me string) string {
	if r.Name != "" {
		return r.Name
	}
	var names []string
	add := func(id string) {
		if id == me || id == r.BridgeBot {
			return
		}
		if m, ok := r.Members[id]; ok && m.Name != "" {
			names = append(names, m.Name)
		}
	}
	for _, h := range r.Heroes {
		add(h)
	}
	if len(names) == 0 {
		ids := make([]string, 0, len(r.Members))
		for id := range r.Members {
			ids = append(ids, id)
		}
		sort.Strings(ids)
		for _, id := range ids {
			add(id)
		}
	}
	if len(names) == 0 {
		return "Chat"
	}
	if len(names) > 3 {
		names = append(names[:3], "…")
	}
	return strings.Join(names, ", ")
}

// Caps turns the bridge's features into what a client may offer. Nothing a
// bridge did not claim is offered.
func (r *RoomInfo) Caps() Caps {
	f := r.Features
	if f == nil {
		return Caps{}
	}
	c := Caps{
		Reply: f.Reply >= 1, Edit: f.Edit >= 1, EditMaxAge: int64(f.EditMaxAge), Delete: f.Delete >= 1,
		Reaction: f.Reaction >= 1, Thread: f.Thread >= 1, MaxText: f.MaxText,
		ReadReceipts: f.ReadReceipts, Typing: f.Typing,
	}
	for _, ft := range f.File {
		for _, lvl := range ft.MimeTypes {
			if lvl >= 1 {
				c.Files = true
			}
		}
		if ft.MaxSize > c.MaxFileBytes {
			c.MaxFileBytes = ft.MaxSize
		}
	}
	return c
}

// Title2 names a member for display (a typing notice, a sender line).
func (r *RoomInfo) Title2(mxid string) string {
	if m, ok := r.Members[mxid]; ok && m.Name != "" {
		return m.Name
	}
	return localpart(mxid)
}

// PeerAvatar is the avatar of the other person in a one-to-one chat.
func (r *RoomInfo) PeerAvatar(me string) string {
	ids := make([]string, 0, len(r.Members))
	for id := range r.Members {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	for _, id := range ids {
		if id != me && id != r.BridgeBot && r.Members[id].Avatar != "" && !strings.HasPrefix(id, "@aseman_") {
			return r.Members[id].Avatar
		}
	}
	return ""
}
