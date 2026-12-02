package hub

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"regexp"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// Errors a send can fail with. The API shows their text to the person.
var (
	ErrEmpty       = errors.New("there is nothing to send")
	ErrTooLong     = errors.New("that message is longer than this network allows")
	ErrNotAllowed  = errors.New("this chat does not support that")
	ErrNotYours    = errors.New("you can only change your own messages")
	ErrBadTxn      = errors.New("the transaction id is not valid")
	ErrFileTooBig  = errors.New("that file is larger than this network allows")
	ErrUnknownKind = errors.New("unknown message kind")
)

// maxText is a sanity bound for networks that declare no limit.
const maxText = 65536

// MaxUpload is the largest file the gateway takes from a client (the proxy and the homeserver
// are set to match). A chat states this, not what its network would take, as the limit a person
// can send within: WhatsApp takes 2000 MiB, and a client offered that would send a video the
// gateway can only refuse.
const MaxUpload = 64 << 20

var txnRe = regexp.MustCompile(`^[A-Za-z0-9_.-]{1,64}$`)

func newTxn() string {
	b := make([]byte, 12)
	_, _ = rand.Read(b)
	return "gw-" + hex.EncodeToString(b)
}

// SendReq is a message the person writes. It is the only way anything gets
// written to a chat: whatever is sent here reaches the remote network.
type SendReq struct {
	Text    string `json:"text"`
	ReplyTo string `json:"reply_to,omitempty"`
	Thread  string `json:"thread,omitempty"`
	// EditOf replaces the text of one of the person's own messages.
	EditOf string `json:"edit_of,omitempty"`
	// Emote sends "/me"-style text.
	Emote bool `json:"emote,omitempty"`
	// Txn makes a retry safe: the same txn never sends twice.
	Txn string `json:"txn,omitempty"`
}

// level reads a declared support level, and whether the room declared one at all.
func (u *User) declared(rm *room, pick func(*unified.Caps) bool) (declared, allowed bool) {
	if rm.info.Features == nil {
		return false, true
	}
	c := rm.info.Caps()
	return true, pick(&c)
}

// Send writes a text message (or an edit) to a chat and returns its event id.
func (u *User) Send(ctx context.Context, chatID string, req SendReq) (string, error) {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return "", err
	}
	text := strings.TrimSpace(req.Text)
	if text == "" {
		return "", ErrEmpty
	}
	if len(req.Text) > maxText {
		return "", ErrTooLong
	}
	caps := rm.info.Caps()
	if caps.MaxText > 0 && utf8.RuneCountInString(text) > caps.MaxText {
		return "", fmt.Errorf("%w (%d characters at most)", ErrTooLong, caps.MaxText)
	}
	txn := req.Txn
	if txn == "" {
		txn = newTxn()
	} else if !txnRe.MatchString(txn) {
		return "", ErrBadTxn
	}

	msgtype := "m.text"
	if req.Emote {
		msgtype = "m.emote"
	}
	content := map[string]any{"msgtype": msgtype, "body": text}
	switch {
	case req.EditOf != "":
		if d, ok := u.declared(rm, func(c *unified.Caps) bool { return c.Edit }); d && !ok {
			return "", fmt.Errorf("%w: editing", ErrNotAllowed)
		}
		u.mu.Lock()
		target, found := rm.agg.Message(req.EditOf)
		mine := found && target.Sender.Me
		age := time.Duration(0)
		if found {
			age = time.Since(time.UnixMilli(target.TS))
		}
		u.mu.Unlock()
		if found && !mine {
			return "", ErrNotYours
		}
		if found && caps.EditMaxAge > 0 && age > time.Duration(caps.EditMaxAge)*time.Second {
			return "", fmt.Errorf("%w: it is too old to edit", ErrNotAllowed)
		}
		content = map[string]any{"msgtype": msgtype, "body": "* " + text,
			"m.new_content": map[string]any{"msgtype": msgtype, "body": text},
			"m.relates_to":  map[string]any{"rel_type": "m.replace", "event_id": req.EditOf}}
	case req.Thread != "":
		if d, ok := u.declared(rm, func(c *unified.Caps) bool { return c.Thread }); d && !ok {
			return "", fmt.Errorf("%w: threads", ErrNotAllowed)
		}
		rel := map[string]any{"rel_type": "m.thread", "event_id": req.Thread, "is_falling_back": req.ReplyTo == ""}
		reply := req.ReplyTo
		if reply == "" {
			reply = req.Thread
		}
		rel["m.in_reply_to"] = map[string]any{"event_id": reply}
		content["m.relates_to"] = rel
	case req.ReplyTo != "":
		if d, ok := u.declared(rm, func(c *unified.Caps) bool { return c.Reply }); d && !ok {
			return "", fmt.Errorf("%w: replies", ErrNotAllowed)
		}
		content["m.relates_to"] = map[string]any{"m.in_reply_to": map[string]any{"event_id": req.ReplyTo}}
	}
	return u.mx.Send(ctx, roomID, "m.room.message", txn, content)
}

// MediaReq is a file the person sends.
type MediaReq struct {
	Name string
	Mime string
	Size int64
	Body io.Reader
	// Caption is the text sent with the file.
	Caption string
	ReplyTo string
	Txn     string
	// Voice marks an audio clip as a voice message.
	Voice bool
	// Width, Height and DurationMS are optional metadata a client knows.
	Width, Height int
	DurationMS    int64
}

// msgtypeOf picks the Matrix message type of a file from its MIME type.
func msgtypeOf(mime string) string {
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

// SendMedia uploads a file and sends it.
func (u *User) SendMedia(ctx context.Context, chatID string, req MediaReq) (string, error) {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return "", err
	}
	if req.Body == nil || req.Size == 0 {
		return "", ErrEmpty
	}
	if d, ok := u.declared(rm, func(c *unified.Caps) bool { return c.Files }); d && !ok {
		return "", fmt.Errorf("%w: files", ErrNotAllowed)
	}
	mime := req.Mime
	if mime == "" {
		mime = "application/octet-stream"
	}
	// The bridge says which media types it takes as which kind; one it refuses as an image or
	// a clip goes as a plain file where it takes those (a bridge refuses the rest of the send).
	msgtype, max, ok := rm.info.FileKind(msgtypeOf(mime), mime)
	if !ok {
		return "", fmt.Errorf("%w: files of this type (%s)", ErrNotAllowed, mime)
	}
	if max > 0 && req.Size > max {
		return "", fmt.Errorf("%w (%d bytes at most)", ErrFileTooBig, max)
	}
	txn := req.Txn
	if txn == "" {
		txn = newTxn()
	} else if !txnRe.MatchString(txn) {
		return "", ErrBadTxn
	}
	name := req.Name
	if name == "" {
		name = "file"
	}
	mxc, err := u.mx.Upload(ctx, mime, name, req.Size, req.Body)
	if err != nil {
		return "", err
	}
	info := map[string]any{"mimetype": mime, "size": req.Size}
	if req.Width > 0 {
		info["w"] = req.Width
	}
	if req.Height > 0 {
		info["h"] = req.Height
	}
	if req.DurationMS > 0 {
		info["duration"] = req.DurationMS
	}
	body := name
	content := map[string]any{"msgtype": msgtype, "body": body, "filename": name, "url": mxc, "info": info}
	if caption := strings.TrimSpace(req.Caption); caption != "" {
		content["body"], content["filename"] = caption, name
	}
	if req.Voice && msgtype == "m.audio" {
		content["org.matrix.msc3245.voice"] = map[string]any{}
	}
	if req.ReplyTo != "" {
		content["m.relates_to"] = map[string]any{"m.in_reply_to": map[string]any{"event_id": req.ReplyTo}}
	}
	return u.mx.Send(ctx, roomID, "m.room.message", txn, content)
}

// React adds an emoji to a message; Unreact takes it back.
func (u *User) React(ctx context.Context, chatID, eventID, key string, on bool) error {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return err
	}
	key = strings.TrimSpace(key)
	if key == "" || utf8.RuneCountInString(key) > 32 || eventID == "" {
		return ErrEmpty
	}
	if d, ok := u.declared(rm, func(c *unified.Caps) bool { return c.Reaction }); d && !ok {
		return fmt.Errorf("%w: reactions", ErrNotAllowed)
	}
	if on {
		_, err = u.mx.Send(ctx, roomID, "m.reaction", newTxn(), map[string]any{
			"m.relates_to": map[string]any{"rel_type": "m.annotation", "event_id": eventID, "key": key}})
		return err
	}
	u.mu.Lock()
	id, ok := rm.agg.MyReaction(eventID, key)
	u.mu.Unlock()
	if !ok {
		return nil // nothing of theirs to take back
	}
	return u.mx.Redact(ctx, roomID, id, newTxn(), "")
}

// Delete removes one of the person's own messages.
func (u *User) Delete(ctx context.Context, chatID, eventID string) error {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return err
	}
	if d, ok := u.declared(rm, func(c *unified.Caps) bool { return c.Delete }); d && !ok {
		return fmt.Errorf("%w: deleting", ErrNotAllowed)
	}
	u.mu.Lock()
	target, found := rm.agg.Message(eventID)
	mine := found && target.Sender.Me
	u.mu.Unlock()
	if found && !mine {
		return ErrNotYours
	}
	return u.mx.Redact(ctx, roomID, eventID, newTxn(), "")
}

// MarkRead says the person has read a chat up to a message.
func (u *User) MarkRead(ctx context.Context, chatID, eventID string) error {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return err
	}
	if eventID == "" {
		u.mu.Lock()
		if last := rm.agg.Last(); last != nil {
			eventID = last.ID
		}
		u.mu.Unlock()
	}
	if eventID == "" {
		return nil
	}
	if err := u.mx.MarkRead(ctx, roomID, eventID); err != nil {
		return err
	}
	u.mu.Lock()
	rm.unread, rm.highlights = 0, 0
	c := u.chatLocked(rm)
	u.emitLocked(unified.Event{Type: "chat", ChatID: c.ID, Chat: c})
	u.mu.Unlock()
	return nil
}

// Typing tells the chat the person is (or stopped) typing, when it shows that.
func (u *User) Typing(ctx context.Context, chatID string, typing bool) error {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return err
	}
	if rm.info.Features != nil && !rm.info.Caps().Typing {
		return nil // the network has no typing notices: not an error, nothing to do
	}
	return u.mx.Typing(ctx, roomID, typing)
}

// Media is an opened download.
type Media struct {
	Body        io.ReadCloser
	ContentType string
	Length      int64
}

// OpenMedia fetches a file by its gateway token.
func (u *User) OpenMedia(ctx context.Context, token string) (*Media, error) {
	u.touch()
	mxc, ok := unified.MXC(token)
	if !ok {
		return nil, ErrNoSuchChat
	}
	resp, err := u.mx.Download(ctx, mxc)
	if err != nil {
		return nil, err
	}
	return &Media{Body: resp.Body, ContentType: resp.Header.Get("Content-Type"), Length: resp.ContentLength}, nil
}
