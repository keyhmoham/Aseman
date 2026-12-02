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
	// CreatedAt is when the room was made (ms): the time a chat is placed by until it has a message.
	CreatedAt int64
	Members   map[string]Member
	Joined    int
	Invited   int
	Heroes    []string
}

// Bridged reports whether a bridge owns the room: only those are shown.
func (r *RoomInfo) Bridged() bool { return r.Platform != "" }

func NewRoomInfo(id string) *RoomInfo { return &RoomInfo{RoomID: id, Members: map[string]Member{}} }

type features struct {
	Reply        int      `json:"reply"`
	Edit         int      `json:"edit"`
	EditMaxCount int      `json:"edit_max_count"`
	EditMaxAge   int      `json:"edit_max_age"`
	Delete       int      `json:"delete"`
	DeleteForMe  bool     `json:"delete_for_me"`
	DeleteMaxAge int      `json:"delete_max_age"`
	Reaction     int      `json:"reaction"`
	ReactionMax  int      `json:"reaction_count"`
	Allowed      []string `json:"allowed_reactions"`
	CustomEmoji  bool     `json:"custom_emoji_reactions"`
	Thread       int      `json:"thread"`
	MaxText      int      `json:"max_text_length"`
	ReadReceipts bool     `json:"read_receipts"`
	Typing       bool     `json:"typing_notifications"`
	Location     int      `json:"location_message"`
	Poll         int      `json:"poll"`
	PollEnd      int      `json:"poll_end"`
	PollHidden   int      `json:"poll_hidden_votes"`
	PollMax      int      `json:"poll_max_options"`
	PollMultiple bool     `json:"poll_multiple_choice_only"`
	PollOptLen   int      `json:"poll_option_max_length"`
	Disappearing *struct {
		Timers []int64 `json:"timers"`
	} `json:"disappearing_timer"`
	Formatting map[string]int `json:"formatting"`
	File       map[string]struct {
		MimeTypes map[string]int `json:"mime_types"`
		MaxSize   int64          `json:"max_size"`
		Caption   int            `json:"caption"`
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
		case "m.room.create":
			if r.CreatedAt == 0 {
				r.CreatedAt = e.OriginServerTS
			}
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
		DeleteForMe: f.DeleteForMe, DeleteMaxAge: int64(f.DeleteMaxAge), CustomEmoji: f.CustomEmoji, Location: f.Location >= 1,
		Poll: f.Poll >= 1, PollEnd: f.PollEnd >= 1, PollHiddenVotes: f.PollHidden >= 1,
		PollMaxOptions: f.PollMax, PollMultipleOnly: f.PollMultiple, PollOptionMaxLength: f.PollOptLen,
		ReactionLimit: f.ReactionMax, AllowedReactions: f.Allowed, EditMaxCount: f.EditMaxCount,
	}
	if f.Disappearing != nil {
		c.Disappearing = f.Disappearing.Timers
	}
	for name, lvl := range f.Formatting {
		if lvl >= 1 {
			c.Formatting = append(c.Formatting, name)
		}
	}
	sort.Strings(c.Formatting)
	supports := func(m map[string]int) bool {
		for _, lvl := range m {
			if lvl >= 1 {
				return true
			}
		}
		return false
	}
	for kind, ft := range f.File {
		ok := supports(ft.MimeTypes)
		if ok {
			c.Files = true
		}
		if ft.MaxSize > c.MaxFileBytes {
			c.MaxFileBytes = ft.MaxSize
		}
		if ok && ft.Caption >= 1 {
			c.Caption = true
		}
		switch kind {
		case "m.image":
			c.Image = ok
		case "m.video":
			c.Video = ok
		case "m.audio":
			c.Audio = ok
		case "org.matrix.msc3245.voice":
			c.Voice = ok
		case "fi.mau.gif":
			c.Gif = ok
		case "m.sticker":
			c.Sticker = ok
		}
	}
	return c
}

// mimeRejected is the level a bridge gives a media type it refuses (mautrix CapLevelRejected).
const mimeRejected = -2

// mimeLevel reads how a declared file kind takes a media type, with the matching the bridge
// framework applies to what it receives (mautrix event.FileFeatures.GetMimeSupport): the exact
// type, the type without its parameters, then "type/*", then "*/*". A type that matches nothing
// is refused.
func mimeLevel(declared map[string]int, mime string) int {
	mime = strings.ToLower(strings.TrimSpace(mime))
	if lvl, ok := declared[mime]; ok {
		return lvl
	}
	if i := strings.IndexByte(mime, ';'); i >= 0 {
		if lvl, ok := declared[strings.TrimSpace(mime[:i])]; ok {
			return lvl
		}
	}
	if i := strings.IndexByte(mime, '/'); i > 0 {
		if lvl, ok := declared[mime[:i]+"/*"]; ok {
			return lvl
		}
	}
	if lvl, ok := declared["*/*"]; ok {
		return lvl
	}
	return mimeRejected
}

// FileKind says how a file of a media type is sent to this room: the Matrix message type the
// bridge takes it as, and the most it takes of that kind (0: no limit stated).
//
// natural is the kind the type is usually sent as (an image as m.image). A bridge lists, per
// kind, which media types it takes, and refuses the rest, so a type refused as its own kind
// (WhatsApp takes no HEIC photo as an image, and no WAV clip as audio) is sent as a plain file
// when the bridge takes that, which is what the network's own app does with it. ok is false when
// the room takes the type as neither. A room that declares no file kinds is sent the natural one.
func (r *RoomInfo) FileKind(natural, mime string) (kind string, max int64, ok bool) {
	f := r.Features
	if f == nil || len(f.File) == 0 {
		return natural, 0, true
	}
	for _, k := range []string{natural, "m.file"} {
		if ft, declared := f.File[k]; declared && mimeLevel(ft.MimeTypes, mime) > mimeRejected {
			return k, ft.MaxSize, true
		}
	}
	return "", 0, false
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
