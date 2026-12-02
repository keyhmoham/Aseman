package api

import (
	"encoding/json"
	"fmt"
	"net/http"
	"time"
)

// GET /events — a server-sent event stream.
//
// It opens with one `snapshot` event (every chat as it is now), then sends one
// event per change, named by its type: chat, chat_remove, message,
// message_update, typing, sync (a network's chat list is filling or has settled:
// platform, state "syncing"|"idle", count). A heartbeat comment keeps the connection alive. The
// stream ends if the client falls too far behind; it then reconnects and gets
// a new snapshot, so it never has to reconcile a gap.
func (s *Server) events(w http.ResponseWriter, r *http.Request) {
	fl, ok := w.(http.Flusher)
	if !ok {
		failCode(w, http.StatusInternalServerError, "no_streaming", "streaming is not available")
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	ch, cancel := u.Subscribe()
	defer cancel()
	h := w.Header()
	h.Set("Content-Type", "text/event-stream")
	h.Set("Cache-Control", "no-cache")
	h.Set("X-Accel-Buffering", "no") // nginx must not hold the stream back
	w.WriteHeader(http.StatusOK)

	emit := func(name string, v any) bool {
		b, err := json.Marshal(v)
		if err != nil {
			return false
		}
		if _, err := fmt.Fprintf(w, "event: %s\ndata: %s\n\n", name, b); err != nil {
			return false
		}
		fl.Flush()
		return true
	}
	if !emit("snapshot", map[string]any{"chats": u.Chats()}) {
		return
	}
	beat := time.NewTicker(20 * time.Second)
	defer beat.Stop()
	for {
		select {
		case <-r.Context().Done():
			return
		case e, open := <-ch:
			if !open {
				return
			}
			if !emit(e.Type, e) {
				return
			}
		case <-beat.C:
			if _, err := fmt.Fprint(w, ": keepalive\n\n"); err != nil {
				return
			}
			fl.Flush()
		}
	}
}
