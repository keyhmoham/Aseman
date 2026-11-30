// Package unified is the one shape every messenger is presented in.
//
// The Flutter client only ever sees these types, whatever network a chat came
// from. What differs between networks (what a chat can do, how it is named)
// is carried as data in Chat.Caps and Chat.Platform, never as a different type.
package unified

import "encoding/base64"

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
	Key   string `json:"key"`
	Count int    `json:"count"`
	Mine  bool   `json:"mine"`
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
	Type    string   `json:"type"` // chat, chat_remove, message, message_update, typing, read, bridge
	ChatID  string   `json:"chat_id,omitempty"`
	Chat    *Chat    `json:"chat,omitempty"`
	Message *Message `json:"message,omitempty"`
	Typing  []string `json:"typing,omitempty"`
	// Platform and State describe a bridge event (a login or bridge going up or down).
	Platform string `json:"platform,omitempty"`
	State    string `json:"state,omitempty"`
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
