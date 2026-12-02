package api

import (
	"io"
	"net/http"
	"path"
	"strconv"
	"strings"
	"unicode"

	"github.com/keyhmoham/aseman/gateway/internal/hub"
)

// maxUpload is the largest file the gateway takes from a client.
const maxUpload = hub.MaxUpload

// GET /chats
func (s *Server) chats(w http.ResponseWriter, r *http.Request) {
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"chats": u.Chats()})
}

// GET /chats/{chat}
func (s *Server) chat(w http.ResponseWriter, r *http.Request) {
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	c, err := u.Chat(r.PathValue("chat"))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"chat": c})
}

// GET /chats/{chat}/messages?before=<token>&limit=40
func (s *Server) history(w http.ResponseWriter, r *http.Request) {
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	limit, _ := strconv.Atoi(r.URL.Query().Get("limit"))
	page, err := u.History(r.Context(), r.PathValue("chat"), r.URL.Query().Get("before"), limit)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, page)
}

// POST /chats/{chat}/messages — the one way text reaches a remote network.
func (s *Server) send(w http.ResponseWriter, r *http.Request) {
	var in hub.SendReq
	if !decode(w, r, &in) {
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	id, err := u.Send(r.Context(), r.PathValue("chat"), in)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"event_id": id})
}

// safeName keeps a client-chosen file name to a plain name.
func safeName(name string) string {
	name = path.Base(strings.ReplaceAll(name, "\\", "/"))
	name = strings.Map(func(r rune) rune {
		if unicode.IsControl(r) {
			return -1
		}
		return r
	}, name)
	if name == "." || name == ".." || name == "/" || name == "" {
		return "file"
	}
	if len(name) > 120 {
		name = name[len(name)-120:]
	}
	return name
}

// POST /chats/{chat}/media?name=&caption=&reply_to=&txn=&voice=1
// The body is the file itself; its Content-Type is its type.
func (s *Server) sendMedia(w http.ResponseWriter, r *http.Request) {
	if r.ContentLength <= 0 {
		failCode(w, http.StatusLengthRequired, "length_required", "send the file with its length")
		return
	}
	if r.ContentLength > maxUpload {
		failCode(w, http.StatusRequestEntityTooLarge, "too_large", "that file is too large")
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	q := r.URL.Query()
	num := func(k string) int { n, _ := strconv.Atoi(q.Get(k)); return n }
	id, err := u.SendMedia(r.Context(), r.PathValue("chat"), hub.MediaReq{
		Name: safeName(q.Get("name")), Mime: r.Header.Get("Content-Type"), Size: r.ContentLength,
		Body: http.MaxBytesReader(w, r.Body, maxUpload), Caption: q.Get("caption"), ReplyTo: q.Get("reply_to"),
		Txn: q.Get("txn"), Voice: q.Get("voice") == "1", Width: num("w"), Height: num("h"), DurationMS: int64(num("duration_ms")),
	})
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"event_id": id})
}

// DELETE /chats/{chat}/messages/{event}
func (s *Server) deleteMessage(w http.ResponseWriter, r *http.Request) {
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if err := u.Delete(r.Context(), r.PathValue("chat"), r.PathValue("event")); err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"ok": true})
}

// PUT|DELETE /chats/{chat}/messages/{event}/reactions/{key}
func (s *Server) react(on bool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		u, err := s.user(r)
		if err != nil {
			fail(w, err, s.Log)
			return
		}
		if err := u.React(r.Context(), r.PathValue("chat"), r.PathValue("event"), r.PathValue("key"), on); err != nil {
			fail(w, err, s.Log)
			return
		}
		write(w, http.StatusOK, map[string]any{"ok": true})
	}
}

// POST /chats/{chat}/polls {"question": "...", "answers": ["..."], "max_selections": 1, "hidden": false}
func (s *Server) startPoll(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Question      string   `json:"question"`
		Answers       []string `json:"answers"`
		MaxSelections int      `json:"max_selections"`
		Hidden        bool     `json:"hidden"`
	}
	if !decode(w, r, &in) {
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	id, err := u.StartPoll(r.Context(), r.PathValue("chat"), hub.PollReq{Question: in.Question, Answers: in.Answers, MaxSelections: in.MaxSelections, Hidden: in.Hidden})
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"id": id})
}

// PUT /chats/{chat}/polls/{event}/vote {"answers": ["id", ...]}
func (s *Server) vote(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Answers []string `json:"answers"`
	}
	if !decode(w, r, &in) {
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if err := u.Vote(r.Context(), r.PathValue("chat"), r.PathValue("event"), in.Answers); err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"ok": true})
}

// PUT /chats/{chat}/read {"event_id": "..."} (empty: the newest message)
func (s *Server) read(w http.ResponseWriter, r *http.Request) {
	var in struct {
		EventID string `json:"event_id"`
	}
	if !decode(w, r, &in) {
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if err := u.MarkRead(r.Context(), r.PathValue("chat"), in.EventID); err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"ok": true})
}

// PUT /chats/{chat}/typing {"typing": true}
func (s *Server) typing(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Typing bool `json:"typing"`
	}
	if !decode(w, r, &in) {
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if err := u.Typing(r.Context(), r.PathValue("chat"), in.Typing); err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"ok": true})
}

// PUT /chats/{chat}/agent-access {"allow": true}
//
// Records the person's consent that their agents may read this chat. It
// changes a flag and nothing else: the gateway runs no agent, and an agent
// never gets a way to write here.
func (s *Server) agentAccess(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Allow bool `json:"allow"`
	}
	if !decode(w, r, &in) {
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	c, err := u.SetAgentAccess(r.PathValue("chat"), in.Allow)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"chat": c})
}

// inlineSafe are the types a browser may show in place. Anything else a remote
// contact sends (an HTML page, an SVG with a script) is only ever downloaded:
// these answers come from the app's own origin, so showing them would let a
// stranger run code in the app.
func inlineSafe(contentType string) bool {
	ct := strings.ToLower(strings.TrimSpace(strings.SplitN(contentType, ";", 2)[0]))
	switch {
	case ct == "image/svg+xml":
		return false
	case strings.HasPrefix(ct, "image/"), strings.HasPrefix(ct, "audio/"), strings.HasPrefix(ct, "video/"):
		return true
	}
	return false
}

// GET /media/{token}
func (s *Server) media(w http.ResponseWriter, r *http.Request) {
	u, err := s.Hub.User(r.Context(), accountOf(r))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	ctx := r.Context()
	m, err := u.OpenMedia(ctx, r.PathValue("token"))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	defer m.Body.Close()
	h := w.Header()
	h.Set("Content-Security-Policy", "sandbox; default-src 'none'")
	h.Set("Cache-Control", "private, max-age=3600")
	if inlineSafe(m.ContentType) {
		h.Set("Content-Type", m.ContentType)
	} else {
		h.Set("Content-Type", "application/octet-stream")
		h.Set("Content-Disposition", "attachment")
	}
	if m.Length > 0 {
		h.Set("Content-Length", strconv.FormatInt(m.Length, 10))
	}
	w.WriteHeader(http.StatusOK)
	_, _ = io.Copy(w, m.Body)
}
