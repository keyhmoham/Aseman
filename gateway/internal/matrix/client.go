// Package matrix is the gateway's client of Synapse's client-server API.
//
// Every call is made with the gateway appservice's token, naming the person
// it is for with ?user_id= ("masquerading"). Synapse only allows that for the
// users in the appservice's namespace, so the gateway can act only as the
// people it manages, and nobody needs a password or an access token.
package matrix

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"math/rand/v2"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// Error is an error answer of the homeserver.
type Error struct {
	Status       int
	Code         string `json:"errcode"`
	Message      string `json:"error"`
	RetryAfterMS int    `json:"retry_after_ms"`
}

func (e *Error) Error() string {
	return fmt.Sprintf("matrix %d %s: %s", e.Status, e.Code, e.Message)
}

// Is reports whether err is a Matrix error with this errcode.
func Is(err error, code string) bool {
	e, ok := err.(*Error)
	return ok && e.Code == code
}

// Client talks to one homeserver as the gateway appservice.
type Client struct {
	BaseURL string
	ASToken string
	HTTP    *http.Client
}

// New makes a client. The HTTP client has no overall timeout: /sync long
// polls, so every call carries its own context deadline.
func New(baseURL, asToken string) *Client {
	return &Client{BaseURL: strings.TrimRight(baseURL, "/"), ASToken: asToken, HTTP: &http.Client{}}
}

// User is the client acting as one managed person.
type User struct {
	c    *Client
	MXID string
}

// As returns the client acting as mxid.
func (c *Client) As(mxid string) *User { return &User{c: c, MXID: mxid} }

func (c *Client) do(ctx context.Context, method, path string, query url.Values, body any, out any) error {
	var rd io.Reader
	if body != nil {
		b, err := json.Marshal(body)
		if err != nil {
			return err
		}
		rd = bytes.NewReader(b)
	}
	u := c.BaseURL + path
	if len(query) > 0 {
		u += "?" + query.Encode()
	}
	req, err := http.NewRequestWithContext(ctx, method, u, rd)
	if err != nil {
		return err
	}
	req.Header.Set("Authorization", "Bearer "+c.ASToken)
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	resp, err := c.HTTP.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	raw, err := io.ReadAll(io.LimitReader(resp.Body, 64<<20))
	if err != nil {
		return err
	}
	if resp.StatusCode >= 300 {
		e := &Error{Status: resp.StatusCode}
		_ = json.Unmarshal(raw, e)
		if e.Code == "" {
			e.Code = "M_UNKNOWN"
			e.Message = strings.TrimSpace(string(raw))
		}
		return e
	}
	if out != nil && len(raw) > 0 {
		return json.Unmarshal(raw, out)
	}
	return nil
}

func (u *User) q(extra url.Values) url.Values {
	v := url.Values{}
	for k, vs := range extra {
		v[k] = vs
	}
	v.Set("user_id", u.MXID)
	return v
}

func esc(s string) string { return url.PathEscape(s) }

// Register creates the person's Matrix user. An existing user is not an error.
func (c *Client) Register(ctx context.Context, localpart string) error {
	err := c.do(ctx, http.MethodPost, "/_matrix/client/v3/register", nil,
		map[string]any{"type": "m.login.application_service", "username": localpart, "inhibit_login": true}, nil)
	if Is(err, "M_USER_IN_USE") {
		return nil
	}
	return err
}

// Event is a Matrix event as the gateway reads it.
type Event struct {
	EventID        string          `json:"event_id"`
	Type           string          `json:"type"`
	Sender         string          `json:"sender"`
	RoomID         string          `json:"room_id,omitempty"`
	StateKey       *string         `json:"state_key,omitempty"`
	OriginServerTS int64           `json:"origin_server_ts"`
	Redacts        string          `json:"redacts,omitempty"`
	Content        json.RawMessage `json:"content"`
	Unsigned       struct {
		TransactionID string `json:"transaction_id"`
	} `json:"unsigned"`
}

// Timeline is a run of room events.
type Timeline struct {
	Events    []Event `json:"events"`
	Limited   bool    `json:"limited"`
	PrevBatch string  `json:"prev_batch"`
}

// JoinedRoom is what a sync says about a room the person is in.
type JoinedRoom struct {
	Summary struct {
		Heroes             []string `json:"m.heroes"`
		JoinedMemberCount  int      `json:"m.joined_member_count"`
		InvitedMemberCount int      `json:"m.invited_member_count"`
	} `json:"summary"`
	State               struct{ Events []Event } `json:"state"`
	Timeline            Timeline                 `json:"timeline"`
	Ephemeral           struct{ Events []Event } `json:"ephemeral"`
	AccountData         struct{ Events []Event } `json:"account_data"`
	UnreadNotifications struct {
		NotificationCount int `json:"notification_count"`
		HighlightCount    int `json:"highlight_count"`
	} `json:"unread_notifications"`
}

// SyncResponse is the part of /sync the gateway uses.
type SyncResponse struct {
	NextBatch string `json:"next_batch"`
	Rooms     struct {
		Join   map[string]*JoinedRoom     `json:"join"`
		Invite map[string]json.RawMessage `json:"invite"`
		Leave  map[string]json.RawMessage `json:"leave"`
	} `json:"rooms"`
}

// SyncFilter keeps the answers small: members are loaded lazily and only the
// ephemeral types the gateway uses are asked for. Timeline event types are
// deliberately not restricted: room renames and the bridge's own info updates
// arrive there as state events, and dropping them would leave stale chats.
//
// Do not add `"presence":{"types":[]}` together with `"account_data":{"types":[]}`:
// Synapse (1.166) then answers an initial sync with no rooms at all. Found by
// the restart check of the hub's integration test, which syncs from scratch
// into rooms that already exist.
const SyncFilter = `{"room":{"state":{"lazy_load_members":true},"timeline":{"limit":30},"ephemeral":{"types":["m.typing"]}}}`

// Sync long-polls for changes since a batch token.
func (u *User) Sync(ctx context.Context, since string, timeout time.Duration) (*SyncResponse, error) {
	q := url.Values{"filter": {SyncFilter}, "timeout": {strconv.Itoa(int(timeout / time.Millisecond))}}
	if since != "" {
		q.Set("since", since)
	}
	var out SyncResponse
	if err := u.c.do(ctx, http.MethodGet, "/_matrix/client/v3/sync", u.q(q), nil, &out); err != nil {
		return nil, err
	}
	return &out, nil
}

// InviteFilter is SyncFilter with one event of timeline: a sync from scratch used only to find the
// invitations still waiting (a room a bridge made while this person's sync was not looking).
const InviteFilter = `{"room":{"state":{"lazy_load_members":true},"timeline":{"limit":1},"ephemeral":{"types":["m.typing"]}}}`

// Pending reads the person's invitations and rooms from scratch, without waiting for news. The
// timeout is made distinct on purpose: Synapse caches the answer of an identical sync request.
func (u *User) Pending(ctx context.Context) (*SyncResponse, error) {
	q := url.Values{"filter": {InviteFilter}, "timeout": {strconv.Itoa(1 + rand.IntN(900))}}
	var out SyncResponse
	if err := u.c.do(ctx, http.MethodGet, "/_matrix/client/v3/sync", u.q(q), nil, &out); err != nil {
		return nil, err
	}
	return &out, nil
}

// Join accepts an invitation (or joins a public room).
func (u *User) Join(ctx context.Context, roomID string) error {
	return u.c.do(ctx, http.MethodPost, "/_matrix/client/v3/join/"+esc(roomID), u.q(nil), map[string]any{}, nil)
}

// Send writes an event to a room and returns its id. txn makes retries safe.
func (u *User) Send(ctx context.Context, roomID, eventType, txn string, content any) (string, error) {
	var out struct {
		EventID string `json:"event_id"`
	}
	path := "/_matrix/client/v3/rooms/" + esc(roomID) + "/send/" + esc(eventType) + "/" + esc(txn)
	if err := u.c.do(ctx, http.MethodPut, path, u.q(nil), content, &out); err != nil {
		return "", err
	}
	return out.EventID, nil
}

// Redact removes an event.
func (u *User) Redact(ctx context.Context, roomID, eventID, txn, reason string) error {
	path := "/_matrix/client/v3/rooms/" + esc(roomID) + "/redact/" + esc(eventID) + "/" + esc(txn)
	body := map[string]any{}
	if reason != "" {
		body["reason"] = reason
	}
	return u.c.do(ctx, http.MethodPut, path, u.q(nil), body, nil)
}

// MessagesPage is a page of room history.
type MessagesPage struct {
	Start string  `json:"start"`
	End   string  `json:"end"`
	Chunk []Event `json:"chunk"`
	State []Event `json:"state"`
}

// HistoryFilter is what a page of history is asked to hold: everything the aggregator turns into
// a message, a change to one, or a count on one. Polls are three event types of their own (the
// poll, each person's vote, its end): a history without them loses a poll the person sent (and
// every vote on any poll) the moment the chat is read again, though live sync, which asks for
// no types, showed them. The aggregator's own list is checked against this in its tests.
const HistoryFilter = `{"types":["m.room.message","m.room.redaction","m.reaction","m.sticker","m.room.encrypted",` +
	`"org.matrix.msc3381.poll.start","org.matrix.msc3381.poll.response","org.matrix.msc3381.poll.end",` +
	`"m.poll.start","m.poll.response","m.poll.end"],"lazy_load_members":true}`

// Messages reads history backwards from a token ("" = the newest).
func (u *User) Messages(ctx context.Context, roomID, from string, limit int) (*MessagesPage, error) {
	q := url.Values{"dir": {"b"}, "limit": {strconv.Itoa(limit)}, "filter": {HistoryFilter}}
	if from != "" {
		q.Set("from", from)
	}
	var out MessagesPage
	if err := u.c.do(ctx, http.MethodGet, "/_matrix/client/v3/rooms/"+esc(roomID)+"/messages", u.q(q), nil, &out); err != nil {
		return nil, err
	}
	return &out, nil
}

// State reads the whole current state of a room.
func (u *User) State(ctx context.Context, roomID string) ([]Event, error) {
	var out []Event
	err := u.c.do(ctx, http.MethodGet, "/_matrix/client/v3/rooms/"+esc(roomID)+"/state", u.q(nil), nil, &out)
	return out, err
}

// MarkRead moves the person's read marker and receipt to eventID.
func (u *User) MarkRead(ctx context.Context, roomID, eventID string) error {
	return u.c.do(ctx, http.MethodPost, "/_matrix/client/v3/rooms/"+esc(roomID)+"/read_markers", u.q(nil),
		map[string]any{"m.fully_read": eventID, "m.read": eventID}, nil)
}

// Typing sets the person's typing state in a room.
func (u *User) Typing(ctx context.Context, roomID string, typing bool) error {
	body := map[string]any{"typing": typing}
	if typing {
		body["timeout"] = 20000
	}
	return u.c.do(ctx, http.MethodPut, "/_matrix/client/v3/rooms/"+esc(roomID)+"/typing/"+esc(u.MXID), u.q(nil), body, nil)
}

// Upload stores media and returns its mxc:// URI. size is the length of data: the homeserver
// refuses an upload that does not state it ("Request must specify a Content-Length"), and a
// request made from a reader Go cannot measure (a client's request body, a limited reader) goes
// out chunked, with no length at all.
func (u *User) Upload(ctx context.Context, contentType, filename string, size int64, data io.Reader) (string, error) {
	if size <= 0 {
		return "", fmt.Errorf("an upload needs its length")
	}
	q := u.q(nil)
	if filename != "" {
		q.Set("filename", filename)
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, u.c.BaseURL+"/_matrix/media/v3/upload?"+q.Encode(), data)
	if err != nil {
		return "", err
	}
	req.ContentLength = size
	req.Header.Set("Authorization", "Bearer "+u.c.ASToken)
	req.Header.Set("Content-Type", contentType)
	resp, err := u.c.HTTP.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if resp.StatusCode >= 300 {
		e := &Error{Status: resp.StatusCode}
		_ = json.Unmarshal(raw, e)
		return "", e
	}
	var out struct {
		URI string `json:"content_uri"`
	}
	if err := json.Unmarshal(raw, &out); err != nil || out.URI == "" {
		return "", fmt.Errorf("the homeserver gave no content_uri")
	}
	return out.URI, nil
}

// Download opens media by mxc:// URI. The caller closes the body.
func (u *User) Download(ctx context.Context, mxc string) (*http.Response, error) {
	server, id, ok := ParseMXC(mxc)
	if !ok {
		return nil, fmt.Errorf("not an mxc uri")
	}
	path := "/_matrix/client/v1/media/download/" + esc(server) + "/" + esc(id)
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, u.c.BaseURL+path+"?"+u.q(nil).Encode(), nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("Authorization", "Bearer "+u.c.ASToken)
	resp, err := u.c.HTTP.Do(req)
	if err != nil {
		return nil, err
	}
	if resp.StatusCode >= 300 {
		defer resp.Body.Close()
		raw, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<16))
		e := &Error{Status: resp.StatusCode}
		_ = json.Unmarshal(raw, e)
		return nil, e
	}
	return resp, nil
}

// ParseMXC splits mxc://server/mediaid.
func ParseMXC(uri string) (server, id string, ok bool) {
	rest, found := strings.CutPrefix(uri, "mxc://")
	if !found {
		return "", "", false
	}
	server, id, found = strings.Cut(rest, "/")
	if !found || server == "" || id == "" || strings.ContainsAny(id, "/?#") {
		return "", "", false
	}
	return server, id, true
}

// Raw makes an arbitrary client-server call as this user. The gateway itself
// does not need it; tests use it to play the part of a bridge.
func (u *User) Raw(ctx context.Context, method, path string, body, out any) error {
	return u.c.do(ctx, method, path, u.q(nil), body, out)
}
