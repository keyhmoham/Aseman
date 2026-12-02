// Package hub runs one Matrix sync loop per signed-in person and turns what it
// sees into the gateway's unified chats, messages and events.
//
// A person's chats are the Matrix rooms that a bridge made for them: a room
// is shown only when it carries the bridge's own state event. Everything a
// client is told is derived from the room's state and timeline; the hub never
// invents a message, and it never writes to a room except through Send,
// which is the one door to a remote network.
package hub

import (
	"context"
	"encoding/json"
	"errors"
	"log/slog"
	"math/rand/v2"
	"sort"
	"strings"
	"sync"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/identity"
	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/store"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// Errors the API maps to statuses.
var (
	ErrNoSuchChat = errors.New("no such chat")
	ErrNotReady   = errors.New("your chats are still loading")
)

// Hub owns every person's UserHub.
type Hub struct {
	M      *matrix.Client
	Server string
	Store  *store.Store
	Log    *slog.Logger
	// SyncTimeout is the long-poll length. Tests shorten it.
	SyncTimeout time.Duration
	// IdleAfter is how long a person's sync loop outlives their last use.
	IdleAfter time.Duration
	// StatusWait is how long a change to a group waits for its bridge to say what it did. Default 8s.
	StatusWait time.Duration
	// SyncQuiet is how long after the last new chat of a network its list is called settled. Default 10s.
	SyncQuiet time.Duration

	mu    sync.Mutex
	users map[string]*User
	ctx   context.Context
	// work tracks every goroutine the hub starts, so shutdown can wait for them
	// (one may be in the middle of writing the state file).
	work sync.WaitGroup
}

// Go runs f on a goroutine that Wait waits for.
func (h *Hub) Go(f func()) {
	h.work.Add(1)
	go func() {
		defer h.work.Done()
		f()
	}()
}

// Wait returns once every goroutine the hub started has finished. Cancel the
// context the hub was made with first.
func (h *Hub) Wait() { h.work.Wait() }

// New makes a hub whose loops stop when ctx is cancelled.
func New(ctx context.Context, m *matrix.Client, server string, st *store.Store, log *slog.Logger) *Hub {
	if log == nil {
		log = slog.Default()
	}
	h := &Hub{M: m, Server: server, Store: st, Log: log, SyncTimeout: 30 * time.Second, IdleAfter: 20 * time.Minute,
		users: map[string]*User{}, ctx: ctx}
	h.Go(h.janitor)
	return h
}

func (h *Hub) janitor() {
	t := time.NewTicker(time.Minute)
	defer t.Stop()
	for {
		select {
		case <-h.ctx.Done():
			return
		case <-t.C:
			h.mu.Lock()
			for id, u := range h.users {
				if u.idle(h.IdleAfter) {
					u.stop()
					delete(h.users, id)
				}
			}
			h.mu.Unlock()
		}
	}
}

// User returns the person's hub, setting the person up on the homeserver and
// starting their sync loop the first time.
func (h *Hub) User(ctx context.Context, account string) (*User, error) {
	if !identity.ValidAccountID(account) {
		return nil, errors.New("not an account id")
	}
	h.mu.Lock()
	u := h.users[account]
	if u != nil {
		h.mu.Unlock()
		u.touch()
		return u, nil
	}
	h.mu.Unlock()

	registered := false
	h.Store.View(account, func(s *store.User) { registered = s.Registered })
	if !registered {
		if err := h.M.Register(ctx, "aseman_"+account); err != nil {
			return nil, err
		}
		if err := h.Store.Update(account, func(s *store.User) { s.Registered = true }); err != nil {
			return nil, err
		}
	}

	h.mu.Lock()
	defer h.mu.Unlock()
	if u = h.users[account]; u != nil {
		return u, nil
	}
	u = newUser(h, account)
	h.users[account] = u
	h.Go(u.run)
	return u, nil
}

// User is one person's view of their chats.
type User struct {
	h       *Hub
	Account string
	MXID    string
	mx      *matrix.User

	ctx    context.Context
	cancel context.CancelFunc
	ready  chan struct{}
	once   sync.Once

	mu       sync.Mutex
	rooms    map[string]*room
	subs     map[chan unified.Event]struct{}
	lastUsed time.Time
	failures int

	// What bridges said about events the person sent (see groups.go).
	statuses   map[string]statusRec
	statusWait map[string][]chan statusResult

	// arrivals follow how a network's chat list is filling (see chatsync.go).
	arrivals map[string]*arrival
}

type room struct {
	info       *unified.RoomInfo
	agg        *unified.Aggregator
	unread     int
	highlights int
	typing     []string
	seenAny    bool
	// listed is set once the room has been counted as a chat of its network (see chatsync.go).
	listed bool
}

func newUser(h *Hub, account string) *User {
	ctx, cancel := context.WithCancel(h.ctx)
	mxid := identity.MXID(account, h.Server)
	return &User{h: h, Account: account, MXID: mxid, mx: h.M.As(mxid), ctx: ctx, cancel: cancel,
		ready: make(chan struct{}), rooms: map[string]*room{}, subs: map[chan unified.Event]struct{}{}, lastUsed: time.Now(),
		statuses: map[string]statusRec{}, statusWait: map[string][]chan statusResult{}, arrivals: map[string]*arrival{}}
}

func (u *User) touch() {
	u.mu.Lock()
	u.lastUsed = time.Now()
	u.mu.Unlock()
}

func (u *User) idle(after time.Duration) bool {
	u.mu.Lock()
	defer u.mu.Unlock()
	return len(u.subs) == 0 && time.Since(u.lastUsed) > after
}

func (u *User) stop() { u.cancel() }

// Ready waits until the first sync has finished.
func (u *User) Ready(ctx context.Context) error {
	select {
	case <-u.ready:
		return nil
	case <-ctx.Done():
		return ErrNotReady
	}
}

func (u *User) run() {
	since := ""
	backoff := time.Second
	for u.ctx.Err() == nil {
		timeout := u.h.SyncTimeout
		if since == "" {
			// The first answer has everything to say, so it does not wait for
			// news. Its timeout is made distinct on purpose: Synapse caches the
			// answer of an identical /sync request (same person, filter and
			// parameters) for two minutes by default, so a gateway restarted
			// within that time would be handed the stale answer of its previous
			// life and not see rooms made since. A request that differs is
			// answered afresh.
			timeout = time.Duration(1+rand.IntN(900)) * time.Millisecond
		}
		ctx, cancel := context.WithTimeout(u.ctx, timeout+30*time.Second)
		r, err := u.mx.Sync(ctx, since, timeout)
		cancel()
		if err != nil {
			if u.ctx.Err() != nil {
				return
			}
			u.h.Log.Warn("sync failed", "account", u.Account, "error", err)
			select {
			case <-u.ctx.Done():
				return
			case <-time.After(backoff):
			}
			if backoff < 30*time.Second {
				backoff *= 2
			}
			continue
		}
		backoff = time.Second
		u.apply(r)
		since = r.NextBatch
		u.once.Do(func() { close(u.ready) })
	}
}

// apply folds one sync answer in and tells subscribers what changed.
func (u *User) apply(r *matrix.SyncResponse) {
	u.acceptInvites(r.Rooms.Invite)

	u.mu.Lock()
	defer u.mu.Unlock()
	changed := map[string]bool{}
	for roomID, jr := range r.Rooms.Join {
		rm := u.rooms[roomID]
		if rm == nil {
			info := unified.NewRoomInfo(roomID)
			rm = &room{info: info, agg: unified.NewAggregator(u.MXID, info)}
			u.rooms[roomID] = rm
			changed[roomID] = true
		}
		before := *rm.info
		rm.info.ApplyState(jr.State.Events)
		if len(jr.Summary.Heroes) > 0 {
			rm.info.Heroes = jr.Summary.Heroes
		}
		if jr.Summary.JoinedMemberCount > 0 {
			rm.info.Joined = jr.Summary.JoinedMemberCount
		}
		var states []matrix.Event
		for _, e := range jr.Timeline.Events {
			if e.StateKey != nil {
				states = append(states, e)
			}
		}
		rm.info.ApplyState(states)
		if rm.info.Name != before.Name || rm.info.Avatar != before.Avatar || rm.info.Platform != before.Platform ||
			rm.info.RoomType != before.RoomType || rm.info.Request != before.Request || rm.info.Blocked != before.Blocked {
			changed[roomID] = true
		}
		if !rm.info.Bridged() {
			continue // a room no bridge made is not a messenger chat
		}
		if !rm.listed && rm.info.RoomType != "space" {
			rm.listed = true
			u.arrivedLocked(rm.info.Platform)
		}
		if n := jr.UnreadNotifications.NotificationCount; n != rm.unread || jr.UnreadNotifications.HighlightCount != rm.highlights {
			rm.unread, rm.highlights = n, jr.UnreadNotifications.HighlightCount
			changed[roomID] = true
		}
		events := append([]matrix.Event(nil), jr.Timeline.Events...)
		sort.SliceStable(events, func(i, j int) bool { return events[i].OriginServerTS < events[j].OriginServerTS })
		for _, e := range events {
			u.recordStatusLocked(rm, e)
			for _, c := range rm.agg.Add(e) {
				typ := "message_update"
				if c.New {
					typ = "message"
				}
				u.emitLocked(unified.Event{Type: typ, ChatID: rm.agg.ChatID, Message: copyMsg(c.Message)})
				changed[roomID] = true
			}
		}
		for _, e := range jr.Ephemeral.Events {
			if e.Type == "m.typing" {
				var c struct {
					UserIDs []string `json:"user_ids"`
				}
				if json.Unmarshal(e.Content, &c) == nil {
					var others []string
					for _, id := range c.UserIDs {
						if id != u.MXID {
							others = append(others, rm.info.Title2(id))
						}
					}
					rm.typing = others
					u.emitLocked(unified.Event{Type: "typing", ChatID: rm.agg.ChatID, Typing: others})
				}
			}
		}
	}
	for roomID := range r.Rooms.Leave {
		if rm, ok := u.rooms[roomID]; ok {
			delete(u.rooms, roomID)
			if rm.info.Bridged() {
				u.emitLocked(unified.Event{Type: "chat_remove", ChatID: unified.ChatID(roomID)})
			}
		}
	}
	for roomID := range changed {
		if rm := u.rooms[roomID]; rm != nil && rm.info.Bridged() && rm.info.RoomType != "space" {
			c := u.chatLocked(rm)
			u.emitLocked(unified.Event{Type: "chat", ChatID: c.ID, Chat: c})
		}
	}
}

// acceptInvites joins the rooms a bridge invited the person to: that is how a bridge shows a
// person a new chat. An invitation from anyone else (another person on this server) is left
// alone. It reports how many rooms were joined.
func (u *User) acceptInvites(invites map[string]json.RawMessage) int {
	joined := 0
	for roomID, raw := range invites {
		if inviter := inviterOf(raw, u.MXID); inviter != "" && !strings.HasPrefix(inviter, "@aseman_") {
			ctx, cancel := context.WithTimeout(u.ctx, 20*time.Second)
			if err := u.mx.Join(ctx, roomID); err != nil {
				u.h.Log.Warn("could not accept a bridge invitation", "room", roomID, "error", err)
			} else {
				joined++
			}
			cancel()
		}
	}
	return joined
}

func inviterOf(raw json.RawMessage, me string) string {
	var inv struct {
		State struct {
			Events []matrix.Event `json:"events"`
		} `json:"invite_state"`
	}
	if json.Unmarshal(raw, &inv) != nil {
		return ""
	}
	for _, e := range inv.State.Events {
		if e.Type == "m.room.member" && e.StateKey != nil && *e.StateKey == me {
			return e.Sender
		}
	}
	return ""
}

func copyMsg(m *unified.Message) *unified.Message {
	c := *m
	c.Reactions = append([]unified.Reaction(nil), m.Reactions...)
	return &c
}

func (u *User) emitLocked(e unified.Event) {
	for ch := range u.subs {
		select {
		case ch <- e:
		default:
			// A client that cannot keep up is cut off; it reconnects and reloads.
			close(ch)
			delete(u.subs, ch)
		}
	}
}

// Subscribe streams events until the returned cancel is called or the stream
// is closed because the client fell behind.
func (u *User) Subscribe() (<-chan unified.Event, func()) {
	ch := make(chan unified.Event, 256)
	u.mu.Lock()
	u.subs[ch] = struct{}{}
	u.lastUsed = time.Now()
	u.mu.Unlock()
	return ch, func() {
		u.mu.Lock()
		if _, ok := u.subs[ch]; ok {
			delete(u.subs, ch)
			close(ch)
		}
		u.lastUsed = time.Now()
		u.mu.Unlock()
	}
}

// capsOf is what a chat states it accepts: what its bridge declares, within what the gateway can
// carry. A bridge may take a file the gateway has no way to take (WhatsApp takes 2000 MiB, the
// gateway 64), and a client told the bridge's limit would send a file only to have it refused.
func capsOf(info *unified.RoomInfo) unified.Caps {
	c := info.Caps()
	if c.Files && (c.MaxFileBytes == 0 || c.MaxFileBytes > MaxUpload) {
		c.MaxFileBytes = MaxUpload
	}
	return c
}

func (u *User) chatLocked(rm *room) *unified.Chat {
	info := rm.info
	c := &unified.Chat{
		ID: rm.agg.ChatID, Platform: info.Platform, LoginID: info.LoginID, RemoteID: info.RemoteID,
		Title: info.Title(u.MXID), Topic: info.Topic, Kind: info.Kind(), Workspace: info.Workspace,
		Members: info.Joined, Unread: rm.unread, Highlights: rm.highlights, Request: info.Request, Blocked: info.Blocked,
		Caps: capsOf(info),
	}
	avatar := info.Avatar
	if avatar == "" && info.Kind() == unified.KindDM {
		avatar = info.PeerAvatar(u.MXID)
	}
	if avatar != "" {
		c.Avatar = "media/" + unified.MediaToken(avatar)
	}
	if len(info.Members) > 0 {
		c.Members = len(info.Members)
	}
	// A chat is placed by its last message. A chat with none yet (a bridge makes a room for every
	// chat of the network, most of them without history) is placed by when its room was made,
	// so it sits among the others by time instead of falling to the end of the list.
	c.ActivityAt = info.CreatedAt
	if last := rm.agg.Last(); last != nil {
		c.Last, c.ActivityAt = copyMsg(last), last.TS
	}
	u.h.Store.View(u.Account, func(s *store.User) { _, c.AgentAccess = s.AgentAccess[info.RoomID] })
	return c
}

// Chats lists the person's chats, newest activity first.
func (u *User) Chats() []*unified.Chat {
	u.touch()
	u.mu.Lock()
	defer u.mu.Unlock()
	out := []*unified.Chat{}
	for _, rm := range u.rooms {
		if rm.info.Bridged() && rm.info.RoomType != "space" {
			out = append(out, u.chatLocked(rm))
		}
	}
	sort.SliceStable(out, func(i, j int) bool {
		if out[i].ActivityAt != out[j].ActivityAt {
			return out[i].ActivityAt > out[j].ActivityAt
		}
		return out[i].Title < out[j].Title
	})
	return out
}

func (u *User) roomFor(chatID string) (*room, string, error) {
	roomID, ok := unified.RoomID(chatID)
	if !ok {
		return nil, "", ErrNoSuchChat
	}
	u.mu.Lock()
	defer u.mu.Unlock()
	rm := u.rooms[roomID]
	if rm == nil || !rm.info.Bridged() {
		return nil, "", ErrNoSuchChat
	}
	return rm, roomID, nil
}

// Chat returns one chat.
func (u *User) Chat(chatID string) (*unified.Chat, error) {
	u.touch()
	rm, _, err := u.roomFor(chatID)
	if err != nil {
		return nil, err
	}
	u.mu.Lock()
	defer u.mu.Unlock()
	return u.chatLocked(rm), nil
}

// Page is a page of history.
type Page struct {
	Messages []*unified.Message `json:"messages"`
	// Next is the token for the page before this one; empty at the start of the chat.
	Next string `json:"next,omitempty"`
}

// History reads a page of messages, oldest first, before the given token.
func (u *User) History(ctx context.Context, chatID, before string, limit int) (*Page, error) {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return nil, err
	}
	if limit <= 0 || limit > 100 {
		limit = 40
	}
	p, err := u.mx.Messages(ctx, roomID, before, limit)
	if err != nil {
		return nil, err
	}
	u.mu.Lock()
	info := *rm.info // the page is rendered with the room as it is now
	u.mu.Unlock()
	events := append([]matrix.Event(nil), p.Chunk...)
	for i := range p.State {
		events = append(events, p.State[i])
	}
	info.ApplyState(p.State)
	page := &Page{Messages: unified.Build(u.MXID, &info, p.Chunk)}
	if p.End != "" && len(p.Chunk) > 0 {
		page.Next = p.End
	}
	return page, nil
}

// SetAgentAccess records whether the person lets their agents read a chat.
// It is only a consent flag the person controls: no agent code runs here.
func (u *User) SetAgentAccess(chatID string, allow bool) (*unified.Chat, error) {
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return nil, err
	}
	if err := u.h.Store.Update(u.Account, func(s *store.User) {
		if allow {
			if s.AgentAccess == nil {
				s.AgentAccess = map[string]time.Time{}
			}
			s.AgentAccess[roomID] = time.Now().UTC()
		} else {
			delete(s.AgentAccess, roomID)
		}
	}); err != nil {
		return nil, err
	}
	u.mu.Lock()
	defer u.mu.Unlock()
	c := u.chatLocked(rm)
	u.emitLocked(unified.Event{Type: "chat", ChatID: c.ID, Chat: c})
	return c, nil
}

// WaitChat waits for a chat to appear (a chat the bridge has just made reaches
// the person a moment after the bridge answered), up to the timeout.
func (u *User) WaitChat(ctx context.Context, chatID string, timeout time.Duration) (*unified.Chat, error) {
	deadline := time.After(timeout)
	for {
		if c, err := u.Chat(chatID); err == nil {
			return c, nil
		}
		select {
		case <-ctx.Done():
			return nil, ErrNoSuchChat
		case <-deadline:
			return nil, ErrNoSuchChat
		case <-time.After(150 * time.Millisecond):
		}
	}
}

// Context is the hub's own lifetime context, for background work.
func (h *Hub) Context() context.Context { return h.ctx }
