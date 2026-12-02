package hub

import (
	"context"
	"io"
	"log/slog"
	"testing"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

func syncUser(t *testing.T, quiet time.Duration) *User {
	t.Helper()
	ctx, cancel := context.WithCancel(context.Background())
	t.Cleanup(cancel)
	h := &Hub{M: matrix.New("http://127.0.0.1:1", "x"), Server: "s.test", Log: slog.New(slog.NewTextHandler(io.Discard, nil)), ctx: ctx, SyncQuiet: quiet}
	return newUser(h, "0000000000000001aaaaaaaaaaaaaaaa")
}

func addListed(u *User, roomID, platform string) {
	info := unified.NewRoomInfo(roomID)
	info.Platform = platform
	u.mu.Lock()
	u.rooms[roomID] = &room{info: info, listed: true}
	u.mu.Unlock()
}

// A burst of new chats says "syncing" once, and "idle" with the count when nothing new has come for a while.
func TestAChatListIsSyncingWhileChatsArriveAndSettlesAfterwards(t *testing.T) {
	u := syncUser(t, 60*time.Millisecond)
	ch, cancel := u.Subscribe()
	defer cancel()

	for i, id := range []string{"!a:s.test", "!b:s.test", "!c:s.test"} {
		addListed(u, id, "whatsapp")
		u.mu.Lock()
		u.arrivedLocked("whatsapp")
		u.mu.Unlock()
		if i == 0 {
			select {
			case e := <-ch:
				if e.Type != "sync" || e.Platform != "whatsapp" || e.State != "syncing" {
					t.Fatalf("first chat of a burst: %+v", e)
				}
			case <-time.After(time.Second):
				t.Fatal("no sync event for the first chat")
			}
		}
	}
	if info := u.SyncInfo("whatsapp", false); info.Chats != 3 || !info.Syncing {
		t.Fatalf("while chats arrive: %+v", info)
	}
	select {
	case e := <-ch:
		if e.Type != "sync" || e.State != "idle" || e.Count != 3 {
			t.Fatalf("a burst is one syncing and one idle: %+v", e)
		}
	case <-time.After(2 * time.Second):
		t.Fatal("the list never settled")
	}
	if info := u.SyncInfo("whatsapp", false); info.Syncing || info.Chats != 3 {
		t.Fatalf("settled: %+v", info)
	}
	// A bridge login still connecting keeps the network "syncing" even with no new chat.
	if !u.SyncInfo("whatsapp", true).Syncing {
		t.Fatal("a login that is still connecting is syncing")
	}
	// Another network's chats are not counted.
	if u.SyncInfo("telegram", false).Chats != 0 {
		t.Fatal("chats of one network counted for another")
	}
}
