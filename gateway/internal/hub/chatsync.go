package hub

import (
	"context"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// A network's chat list does not arrive at once: after a login its bridge makes one room per chat,
// over seconds or minutes, and each reaches the person through the sync loop as it is made. This file
// follows that, so a client can say "syncing WhatsApp, 34 chats so far" and then "34 chats", and so
// the app can ask for the list to be read again when a messenger is connected.

const defaultSyncQuiet = 10 * time.Second

// arrival is how one network's chat list is filling for one person.
type arrival struct {
	last  time.Time
	timer *time.Timer
}

func (u *User) quiet() time.Duration {
	if u.h.SyncQuiet > 0 {
		return u.h.SyncQuiet
	}
	return defaultSyncQuiet
}

// countLocked is how many chats the person has on a network.
func (u *User) countLocked(platform string) int {
	n := 0
	for _, rm := range u.rooms {
		if rm.listed && rm.info.Platform == platform && rm.info.RoomType != "space" && rm.info.Bridged() {
			n++
		}
	}
	return n
}

// arrivedLocked notes that a chat of a network has just appeared. The first of a burst tells
// subscribers the network is syncing; the end of the burst (nothing new for SyncQuiet) tells them
// it has settled.
func (u *User) arrivedLocked(platform string) {
	a := u.arrivals[platform]
	if a == nil {
		a = &arrival{}
		u.arrivals[platform] = a
	}
	first := a.timer == nil
	a.last = time.Now()
	if a.timer != nil {
		a.timer.Reset(u.quiet())
	} else {
		a.timer = time.AfterFunc(u.quiet(), func() { u.settled(platform) })
	}
	if first {
		u.emitLocked(unified.Event{Type: "sync", Platform: platform, State: "syncing", Count: u.countLocked(platform)})
	}
}

func (u *User) settled(platform string) {
	u.mu.Lock()
	defer u.mu.Unlock()
	if u.ctx.Err() != nil {
		return
	}
	if a := u.arrivals[platform]; a != nil {
		a.timer = nil
	}
	u.emitLocked(unified.Event{Type: "sync", Platform: platform, State: "idle", Count: u.countLocked(platform)})
}

// SyncInfo is where a network's chat list stands.
type SyncInfo struct {
	Platform string `json:"platform"`
	// Chats is how many chats of the network the person has now.
	Chats int `json:"chats"`
	// Syncing is true while chats are still arriving.
	Syncing bool `json:"syncing"`
}

// SyncInfo reports a network's chat list. Syncing is also true while the person's bridge login says
// it is still connecting (connecting is passed in by the caller, which asked the bridge).
func (u *User) SyncInfo(platform string, connecting bool) SyncInfo {
	u.touch()
	u.mu.Lock()
	defer u.mu.Unlock()
	a := u.arrivals[platform]
	return SyncInfo{Platform: platform, Chats: u.countLocked(platform), Syncing: connecting || (a != nil && a.timer != nil)}
}

// Reconcile reads the person's rooms from scratch and joins every bridge invitation still waiting.
// The sync loop already does this as invitations arrive; this is for one that was missed (the
// join failed, or the room was made while the loop was down). It returns how many were joined.
func (u *User) Reconcile(ctx context.Context) (int, error) {
	u.touch()
	r, err := u.mx.Pending(ctx)
	if err != nil {
		return 0, err
	}
	return u.acceptInvites(r.Rooms.Invite), nil
}
