// Package unified is the one shape every messenger is presented in.
//
// The Flutter client only ever sees these types, whatever network a chat came
// from. What differs between networks (what a chat can do, how it is named)
// is carried as data in Chat.Caps and Chat.Platform, never as a different type.
package unified

import (
	"encoding/base64"
	"encoding/json"
)

// Kind is what sort of conversation a chat is.
type Kind string

const (
	KindDM      Kind = "dm"
	KindGroup   Kind = "group"
	KindChannel Kind = "channel"
)

// Caps is what a chat accepts, as its bridge reports it (the room's
// com.beeper.room_features state). A zero Caps means "text only": anything a
// bridge does not say it supports is treated as unsupported.
type Caps struct {
	Reply        bool  `json:"reply"`
	Edit         bool  `json:"edit"`
	EditMaxAge   int64 `json:"edit_max_age_s,omitempty"`
	Delete       bool  `json:"delete"`
	Reaction     bool  `json:"reaction"`
	Thread       bool  `json:"thread"`
	Files        bool  `json:"files"`
	MaxFileBytes int64 `json:"max_file_bytes,omitempty"`
	MaxText      int   `json:"max_text,omitempty"`
	ReadReceipts bool  `json:"read_receipts"`
	Typing       bool  `json:"typing"`

	// What the room's bridge says it takes beyond text, as com.beeper.room_features
	// declares it. Nothing is assumed: a feature not declared is off.
	EditMaxCount        int      `json:"edit_max_count,omitempty"`
	DeleteForMe         bool     `json:"delete_for_me,omitempty"`
	DeleteMaxAge        int64    `json:"delete_max_age_s,omitempty"`
	Location            bool     `json:"location,omitempty"`
	Poll                bool     `json:"poll,omitempty"`
	PollEnd             bool     `json:"poll_end,omitempty"`
	PollHiddenVotes     bool     `json:"poll_hidden_votes,omitempty"`
	PollMaxOptions      int      `json:"poll_max_options,omitempty"`
	PollMultipleOnly    bool     `json:"poll_multiple_choice_only,omitempty"`
	PollOptionMaxLength int      `json:"poll_option_max_length,omitempty"`
	ReactionLimit       int      `json:"reaction_limit,omitempty"`
	AllowedReactions    []string `json:"allowed_reactions,omitempty"`
	CustomEmoji         bool     `json:"custom_emoji,omitempty"`
	Disappearing        []int64  `json:"disappearing_ms,omitempty"`
	Formatting          []string `json:"formatting,omitempty"`
	Image               bool     `json:"image,omitempty"`
	Video               bool     `json:"video,omitempty"`
	Audio               bool     `json:"audio,omitempty"`
	Voice               bool     `json:"voice,omitempty"`
	Gif                 bool     `json:"gif,omitempty"`
	Sticker             bool     `json:"sticker,omitempty"`
	Caption             bool     `json:"caption,omitempty"`
}

// Sender is who wrote a message.
type Sender struct {
	ID     string `json:"id"`
	Name   string `json:"name"`
	Avatar string `json:"avatar,omitempty"`
	Me     bool   `json:"me"`
}

// Media is a file, image, video, audio clip or sticker.
type Media struct {
	URL      string `json:"url"` // gateway-relative: media/<token>
	Mime     string `json:"mime,omitempty"`
	Name     string `json:"name,omitempty"`
	Size     int64  `json:"size,omitempty"`
	Width    int    `json:"width,omitempty"`
	Height   int    `json:"height,omitempty"`
	Duration int64  `json:"duration_ms,omitempty"`
	Voice    bool   `json:"voice,omitempty"`
}

// Reaction is one emoji on a message.
type Reaction struct {
	Key   string   `json:"key"`
	Count int      `json:"count"`
	Mine  bool     `json:"mine"`
	By    []string `json:"by,omitempty"` // who, by name (at most 20)
}

// PollAnswer is one choice of a poll.
type PollAnswer struct {
	ID    string `json:"id"`
	Text  string `json:"text"`
	Votes int    `json:"votes"`
	Mine  bool   `json:"mine"`
}

// Poll is a poll message with its votes counted. Votes are hidden (zero) while an
// undisclosed poll is open.
type Poll struct {
	Question      string       `json:"question"`
	Answers       []PollAnswer `json:"answers"`
	MaxSelections int          `json:"max_selections"`
	Disclosed     bool         `json:"disclosed"`
	Ended         bool         `json:"ended"`
	Voters        int          `json:"voters"`
}

// Message is one message of a chat.
type Message struct {
	ID        string     `json:"id"`
	ChatID    string     `json:"chat_id"`
	Sender    Sender     `json:"sender"`
	Kind      string     `json:"kind"` // text, notice, emote, image, video, audio, file, sticker, location
	Body      string     `json:"body"`
	Media     *Media     `json:"media,omitempty"`
	ReplyTo   string     `json:"reply_to,omitempty"`
	Thread    string     `json:"thread,omitempty"`
	Edited    bool       `json:"edited,omitempty"`
	Redacted  bool       `json:"redacted,omitempty"`
	Reactions []Reaction `json:"reactions,omitempty"`
	TS        int64      `json:"ts"`
	TxnID     string     `json:"txn_id,omitempty"` // lets a client match its own pending message
	Location  string     `json:"location,omitempty"`

	// Html is the message's formatted body (HTML), for a client that draws bold,
	// links and quotes. A client must parse it itself against a short allow-list of
	// tags and never render it as HTML.
	Html string `json:"html,omitempty"`
	// Poll is set when the message is a poll.
	Poll *Poll `json:"poll,omitempty"`
	// Native is what the network's bridge added to the event beyond the standard
	// fields (fi.mau.*, com.beeper.*, org.matrix.msc*): the data a network-specific
	// plugin draws a message from. Only keys with those prefixes, and only small ones.
	Native map[string]json.RawMessage `json:"native,omitempty"`
}

// Chat is one conversation on one network.
type Chat struct {
	ID          string   `json:"id"`
	Platform    string   `json:"platform"`
	LoginID     string   `json:"login_id,omitempty"`
	RemoteID    string   `json:"remote_id,omitempty"`
	Title       string   `json:"title"`
	Topic       string   `json:"topic,omitempty"`
	Avatar      string   `json:"avatar,omitempty"`
	Kind        Kind     `json:"kind"`
	Workspace   string   `json:"workspace,omitempty"`
	Members     int      `json:"members,omitempty"`
	Unread      int      `json:"unread"`
	Highlights  int      `json:"highlights,omitempty"`
	Last        *Message `json:"last,omitempty"`
	ActivityAt  int64    `json:"activity_at"`
	Request     bool     `json:"request,omitempty"`
	Blocked     bool     `json:"blocked,omitempty"`
	Caps        Caps     `json:"caps"`
	AgentAccess bool     `json:"agent_access"`
}

// Event is one change a client is told about.
type Event struct {
	Type    string   `json:"type"` // chat, chat_remove, message, message_update, typing, read, bridge, sync
	ChatID  string   `json:"chat_id,omitempty"`
	Chat    *Chat    `json:"chat,omitempty"`
	Message *Message `json:"message,omitempty"`
	Typing  []string `json:"typing,omitempty"`
	// Platform and State describe a bridge event (a login or bridge going up or down) or a
	// chat-list sync ("sync" events: State is "syncing" or "idle", Count the chats of that network).
	Platform string `json:"platform,omitempty"`
	State    string `json:"state,omitempty"`
	Count    int    `json:"count,omitempty"`
}

// ChatID makes the opaque chat id of a Matrix room.
func ChatID(roomID string) string { return base64.RawURLEncoding.EncodeToString([]byte(roomID)) }

// RoomID reads a chat id back.
func RoomID(chatID string) (string, bool) {
	b, err := base64.RawURLEncoding.DecodeString(chatID)
	if err != nil || len(b) == 0 || b[0] != '!' {
		return "", false
	}
	return string(b), true
}

// MediaToken makes the opaque media token of an mxc:// URI.
func MediaToken(mxc string) string { return base64.RawURLEncoding.EncodeToString([]byte(mxc)) }

// MXC reads a media token back.
func MXC(token string) (string, bool) {
	b, err := base64.RawURLEncoding.DecodeString(token)
	if err != nil || len(b) < 7 || string(b[:6]) != "mxc://" {
		return "", false
	}
	return string(b), true
}
