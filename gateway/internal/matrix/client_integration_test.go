package matrix

import (
	"bytes"
	"context"
	"io"
	"os"
	"strings"
	"testing"
	"time"
)

// These run against a real Synapse that has the gateway appservice
// registered (exclusive namespace @aseman_.*). They are skipped unless
// ASEMAN_TEST_SYNAPSE (base URL), ASEMAN_TEST_AS_TOKEN and
// ASEMAN_TEST_SERVER_NAME are set.
func realClient(t *testing.T) (*Client, string) {
	t.Helper()
	base, tok, server := os.Getenv("ASEMAN_TEST_SYNAPSE"), os.Getenv("ASEMAN_TEST_AS_TOKEN"), os.Getenv("ASEMAN_TEST_SERVER_NAME")
	if base == "" || tok == "" || server == "" {
		t.Skip("set ASEMAN_TEST_SYNAPSE, ASEMAN_TEST_AS_TOKEN and ASEMAN_TEST_SERVER_NAME to run against a real Synapse")
	}
	return New(base, tok), server
}

func TestRealSynapseMasqueradeLifecycle(t *testing.T) {
	c, server := realClient(t)
	ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
	defer cancel()
	suffix := strings.ToLower(strings.ReplaceAll(time.Now().Format("150405.000"), ".", ""))
	aLocal, bLocal := "aseman_it"+suffix+"a", "aseman_it"+suffix+"b"
	if err := c.Register(ctx, aLocal); err != nil {
		t.Fatal(err)
	}
	if err := c.Register(ctx, aLocal); err != nil {
		t.Fatalf("registering twice must be fine: %v", err)
	}
	if err := c.Register(ctx, bLocal); err != nil {
		t.Fatal(err)
	}
	alice, bob := c.As("@"+aLocal+":"+server), c.As("@"+bLocal+":"+server)

	var created struct {
		RoomID string `json:"room_id"`
	}
	if err := c.do(ctx, "POST", "/_matrix/client/v3/createRoom", alice.q(nil),
		map[string]any{"invite": []string{bob.MXID}, "preset": "trusted_private_chat", "is_direct": true}, &created); err != nil {
		t.Fatal(err)
	}
	room := created.RoomID

	// Bob sees the invitation in /sync and accepts it.
	first, err := bob.Sync(ctx, "", 0)
	if err != nil || first.NextBatch == "" {
		t.Fatalf("initial sync: %v", err)
	}
	if _, ok := first.Rooms.Invite[room]; !ok {
		t.Fatalf("bob was not shown the invitation: %+v", first.Rooms)
	}
	if err := bob.Join(ctx, room); err != nil {
		t.Fatal(err)
	}

	// A long-poll started before the message wakes up when it arrives.
	got := make(chan *SyncResponse, 1)
	since := first.NextBatch
	go func() {
		// First catch up on the join itself.
		for {
			r, err := bob.Sync(ctx, since, 5*time.Second)
			if err != nil {
				got <- nil
				return
			}
			since = r.NextBatch
			if j := r.Rooms.Join[room]; j != nil {
				for _, e := range j.Timeline.Events {
					if e.Type == "m.room.message" {
						got <- r
						return
					}
				}
			}
		}
	}()
	time.Sleep(300 * time.Millisecond)
	id, err := alice.Send(ctx, room, "m.room.message", "txn-1", map[string]any{"msgtype": "m.text", "body": "hello bob"})
	if err != nil || id == "" {
		t.Fatalf("send: %v", err)
	}
	// Idempotent retry: the same txn id must give the same event.
	if again, err := alice.Send(ctx, room, "m.room.message", "txn-1", map[string]any{"msgtype": "m.text", "body": "hello bob"}); err != nil || again != id {
		t.Fatalf("retry with the same txn must not duplicate: %q vs %q (%v)", again, id, err)
	}
	select {
	case r := <-got:
		if r == nil {
			t.Fatal("sync failed")
		}
	case <-time.After(20 * time.Second):
		t.Fatal("the long poll never saw the message")
	}

	page, err := bob.Messages(ctx, room, "", 10)
	if err != nil || len(page.Chunk) == 0 || page.Chunk[0].EventID != id {
		t.Fatalf("history: %v %+v", err, page)
	}
	if err := bob.MarkRead(ctx, room, id); err != nil {
		t.Fatalf("read marker: %v", err)
	}
	if err := bob.Typing(ctx, room, true); err != nil {
		t.Fatalf("typing: %v", err)
	}
	if state, err := bob.State(ctx, room); err != nil || len(state) == 0 {
		t.Fatalf("state: %v", err)
	}

	// Media round trip through the authenticated media API.
	payload := []byte("not really a png")
	mxc, err := alice.Upload(ctx, "image/png", "x.png", int64(len(payload)), bytes.NewReader(payload))
	if err != nil {
		t.Fatalf("upload: %v", err)
	}
	resp, err := bob.Download(ctx, mxc)
	if err != nil {
		t.Fatalf("download: %v", err)
	}
	body, _ := io.ReadAll(resp.Body)
	resp.Body.Close()
	if !bytes.Equal(body, payload) {
		t.Fatalf("media changed in transit: %q", body)
	}

	if err := alice.Redact(ctx, room, id, "txn-r1", "test"); err != nil {
		t.Fatalf("redact: %v", err)
	}

	// The namespace is the only thing the gateway may act as.
	outsider := c.As("@someone:" + server)
	if _, err := outsider.Sync(ctx, "", 0); err == nil || !Is(err, "M_FORBIDDEN") {
		t.Fatalf("masquerading outside the namespace must be refused: %v", err)
	}
}

func TestParseMXC(t *testing.T) {
	for in, ok := range map[string]bool{
		"mxc://a.b/abc": true, "mxc://a.b/": false, "mxc:///abc": false, "http://a.b/abc": false, "mxc://a.b/x/y": false, "mxc://a.b/x?y": false,
	} {
		if _, _, got := ParseMXC(in); got != ok {
			t.Errorf("%q: got %v want %v", in, got, ok)
		}
	}
}
