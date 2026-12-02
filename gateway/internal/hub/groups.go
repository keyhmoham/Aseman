package hub

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"strings"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// Errors a group change can fail with.
var (
	ErrNotGroup     = errors.New("this chat is not a group")
	ErrNoPower      = errors.New("you are not allowed to do that in this group")
	ErrNoSuchMember = errors.New("that person is not in this group")
	ErrEmptyName    = errors.New("a group needs a name")
	ErrBadTarget    = errors.New("that is not someone on this network")
)

// RefusedError is the network saying no to a change the person asked for. The bridge reverts
// the room to how it was, so nothing is left half done.
type RefusedError struct{ Message string }

func (e *RefusedError) Error() string {
	if e.Message == "" {
		return "the network did not accept that"
	}
	return "the network did not accept that: " + e.Message
}

// Outcome is what became of a change after the bridge handled it.
type Outcome struct {
	// OK: the network accepted it.
	OK bool `json:"ok"`
	// Pending: the bridge did not say in time. The change was sent; it may still go through.
	Pending bool `json:"pending,omitempty"`
	// Unconfirmed: done in Matrix, and the network's answer cannot be seen. That is what leaving a
	// group is: the bridge's answer is sent to a room the person has just left.
	Unconfirmed bool `json:"unconfirmed,omitempty"`
}

// mssType is the event a bridge sends to say what it did with an event a person sent.
const mssType = "com.beeper.message_send_status"

type mss struct {
	RelatesTo struct {
		EventID string `json:"event_id"`
	} `json:"m.relates_to"`
	Status  string `json:"status"`
	Message string `json:"message"`
	Reason  string `json:"reason"`
}

// recordStatusLocked notes a bridge's answer about an event. Callers hold u.mu. Only the
// room's bridge bot is believed: nobody else in a room may tell the gateway an event went through.
func (u *User) recordStatusLocked(rm *room, e matrix.Event) {
	if e.Type != mssType || (rm.info.BridgeBot != "" && e.Sender != rm.info.BridgeBot) {
		return
	}
	var c mss
	if json.Unmarshal(e.Content, &c) != nil || c.RelatesTo.EventID == "" {
		return
	}
	var res *statusResult
	switch c.Status {
	case "SUCCESS":
		res = &statusResult{}
	case "FAIL_PERMANENT", "FAIL_RETRIABLE":
		res = &statusResult{refused: true, message: c.Message}
	default:
		return // not final
	}
	u.statuses[c.RelatesTo.EventID] = statusRec{res: *res, at: time.Now()}
	for _, ch := range u.statusWait[c.RelatesTo.EventID] {
		ch <- *res
	}
	delete(u.statusWait, c.RelatesTo.EventID)
	// Keep the last minute's answers for a request that registers after its answer came.
	for id, rec := range u.statuses {
		if time.Since(rec.at) > time.Minute {
			delete(u.statuses, id)
		}
	}
}

type statusResult struct {
	refused bool
	message string
}

type statusRec struct {
	res statusResult
	at  time.Time
}

// statusWait is how long a change waits for its bridge to say what happened.
func (u *User) statusTimeout() time.Duration {
	if u.h.StatusWait > 0 {
		return u.h.StatusWait
	}
	return 8 * time.Second
}

// outcome waits for the bridge's answer about eventID.
func (u *User) outcome(ctx context.Context, eventID string) (Outcome, error) {
	u.mu.Lock()
	if rec, ok := u.statuses[eventID]; ok {
		u.mu.Unlock()
		return resultOf(rec.res)
	}
	ch := make(chan statusResult, 1)
	u.statusWait[eventID] = append(u.statusWait[eventID], ch)
	u.mu.Unlock()
	t := time.NewTimer(u.statusTimeout())
	defer t.Stop()
	select {
	case res := <-ch:
		return resultOf(res)
	case <-t.C:
	case <-ctx.Done():
	}
	u.mu.Lock()
	delete(u.statusWait, eventID)
	u.mu.Unlock()
	return Outcome{Pending: true}, nil
}

func resultOf(r statusResult) (Outcome, error) {
	if r.refused {
		return Outcome{}, &RefusedError{Message: r.message}
	}
	return Outcome{OK: true}, nil
}

func mapForbidden(err error) error {
	if matrix.Is(err, "M_FORBIDDEN") {
		return ErrNoPower
	}
	return err
}

// groupRoom finds a group the person is in: a chat that is not a one-to-one.
func (u *User) groupRoom(chatID string) (*room, string, error) {
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return nil, "", err
	}
	u.mu.Lock()
	kind := rm.info.Kind()
	u.mu.Unlock()
	if kind == unified.KindDM {
		return nil, "", ErrNotGroup
	}
	return rm, roomID, nil
}

func (u *User) powerLevels(ctx context.Context, roomID string) unified.PowerLevels {
	var raw json.RawMessage
	if err := u.mx.StateEvent(ctx, roomID, "m.room.power_levels", "", &raw); err != nil {
		return unified.ParsePowerLevels(nil)
	}
	return unified.ParsePowerLevels(raw)
}

// GroupInfo reads a group: its details, who is in it and what the person may do to it.
func (u *User) GroupInfo(ctx context.Context, chatID string) (*unified.GroupInfo, error) {
	u.touch()
	rm, roomID, err := u.groupRoom(chatID)
	if err != nil {
		return nil, err
	}
	events, err := u.mx.Members(ctx, roomID, "join", "invite")
	if err != nil {
		return nil, mapForbidden(err)
	}
	members := make([]unified.MemberEvent, 0, len(events))
	for _, e := range events {
		if e.StateKey == nil {
			continue
		}
		var c struct {
			Membership string `json:"membership"`
			Name       string `json:"displayname"`
			Avatar     string `json:"avatar_url"`
		}
		if json.Unmarshal(e.Content, &c) != nil {
			continue
		}
		members = append(members, unified.MemberEvent{UserID: *e.StateKey, Membership: c.Membership, Name: c.Name, Avatar: c.Avatar})
	}
	pl := u.powerLevels(ctx, roomID)
	u.mu.Lock()
	chat := u.chatLocked(rm)
	bot := rm.info.BridgeBot
	u.mu.Unlock()
	return &unified.GroupInfo{
		ChatID: chat.ID, Name: chat.Title, Topic: chat.Topic, Avatar: chat.Avatar, Kind: chat.Kind,
		Members: unified.GroupMembers(members, pl, u.MXID, bot),
		Can:     pl.Can(u.MXID), Level: pl.Level(u.MXID),
	}, nil
}

// GroupEdit is a change to a group's details. A nil field is left as it is.
type GroupEdit struct {
	Name, Topic *string
	// AvatarMXC is an uploaded picture (see UploadAvatar).
	AvatarMXC string
}

// UploadAvatar stores a picture and returns its mxc:// address.
func (u *User) UploadAvatar(ctx context.Context, contentType, name string, size int64, body io.Reader) (string, error) {
	u.touch()
	return u.mx.Upload(ctx, contentType, name, size, body)
}

// EditGroup changes a group's name, topic or picture, each as the person, and waits for the
// network's answer to each. It stops at the first the network refuses.
func (u *User) EditGroup(ctx context.Context, chatID string, edit GroupEdit) (Outcome, error) {
	u.touch()
	_, roomID, err := u.groupRoom(chatID)
	if err != nil {
		return Outcome{}, err
	}
	type change struct {
		typ     string
		content map[string]any
	}
	var changes []change
	if edit.Name != nil {
		name := strings.TrimSpace(*edit.Name)
		if name == "" {
			return Outcome{}, ErrEmptyName
		}
		changes = append(changes, change{"m.room.name", map[string]any{"name": name}})
	}
	if edit.Topic != nil {
		changes = append(changes, change{"m.room.topic", map[string]any{"topic": strings.TrimSpace(*edit.Topic)}})
	}
	if edit.AvatarMXC != "" {
		changes = append(changes, change{"m.room.avatar", map[string]any{"url": edit.AvatarMXC}})
	}
	out := Outcome{OK: true}
	for _, c := range changes {
		id, err := u.mx.SetState(ctx, roomID, c.typ, "", c.content)
		if err != nil {
			return Outcome{}, mapForbidden(err)
		}
		o, err := u.outcome(ctx, id)
		if err != nil {
			return Outcome{}, err
		}
		if o.Pending {
			out = o
		}
	}
	return out, nil
}

// member writes the membership of target in a group as the person and waits for the answer.
func (u *User) member(ctx context.Context, chatID, target string, content map[string]any) (Outcome, error) {
	_, roomID, err := u.groupRoom(chatID)
	if err != nil {
		return Outcome{}, err
	}
	id, err := u.mx.SetState(ctx, roomID, "m.room.member", target, content)
	if err != nil {
		return Outcome{}, mapForbidden(err)
	}
	if target == u.MXID && content["membership"] == "leave" {
		// The bridge tells the room what it did, and the person is no longer in the room to hear it.
		return Outcome{OK: true, Unconfirmed: true}, nil
	}
	return u.outcome(ctx, id)
}

// ghostOK says whether id is a bridge's ghost on this server for the platform: the only
// kind of user a person may add to a bridged group. It keeps the gateway from inviting a
// real Matrix user into a room the bridge owns.
func (u *User) ghostOK(platform, id string) bool {
	return strings.HasPrefix(id, "@"+platform+"_") && strings.HasSuffix(id, ":"+u.h.Server) && !strings.Contains(id[1:], "@")
}

// AddMember invites a person of the network to a group.
func (u *User) AddMember(ctx context.Context, chatID, target string) (Outcome, error) {
	u.touch()
	rm, _, err := u.groupRoom(chatID)
	if err != nil {
		return Outcome{}, err
	}
	u.mu.Lock()
	platform := rm.info.Platform
	u.mu.Unlock()
	if !u.ghostOK(platform, target) {
		return Outcome{}, ErrBadTarget
	}
	return u.member(ctx, chatID, target, map[string]any{"membership": "invite"})
}

// RemoveMember takes someone out of a group.
func (u *User) RemoveMember(ctx context.Context, chatID, target string) (Outcome, error) {
	u.touch()
	rm, _, err := u.groupRoom(chatID)
	if err != nil {
		return Outcome{}, err
	}
	u.mu.Lock()
	bot := rm.info.BridgeBot
	u.mu.Unlock()
	// Whether the target is in the group is Matrix's to say (the member list here is lazily loaded).
	if target == u.MXID || target == bot {
		return Outcome{}, ErrNoSuchMember
	}
	return u.member(ctx, chatID, target, map[string]any{"membership": "leave"})
}

// LeaveGroup leaves a group (on the network too, where its bridge takes it).
func (u *User) LeaveGroup(ctx context.Context, chatID string) (Outcome, error) {
	u.touch()
	return u.member(ctx, chatID, u.MXID, map[string]any{"membership": "leave"})
}

// SetRole makes a member an admin, or an ordinary member again.
func (u *User) SetRole(ctx context.Context, chatID, target string, admin bool) (Outcome, error) {
	u.touch()
	_, roomID, err := u.groupRoom(chatID)
	if err != nil {
		return Outcome{}, err
	}
	if target == u.MXID {
		return Outcome{}, ErrNoPower
	}
	var content map[string]any
	if err := u.mx.StateEvent(ctx, roomID, "m.room.power_levels", "", &content); err != nil {
		return Outcome{}, mapForbidden(err)
	}
	if content == nil {
		content = map[string]any{}
	}
	users, _ := content["users"].(map[string]any)
	if users == nil {
		users = map[string]any{}
	}
	if admin {
		users[target] = unified.Adminship
	} else {
		delete(users, target)
	}
	content["users"] = users
	id, err := u.mx.SetState(ctx, roomID, "m.room.power_levels", "", content)
	if err != nil {
		return Outcome{}, fmt.Errorf("%w", mapForbidden(err))
	}
	return u.outcome(ctx, id)
}
