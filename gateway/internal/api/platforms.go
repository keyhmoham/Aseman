package api

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
	"github.com/keyhmoham/aseman/gateway/internal/identity"
	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// platformView is one network as a client sees it.
type platformView struct {
	ID        string             `json:"id"`
	Name      string             `json:"name"`
	State     string             `json:"state"` // up, down, error, disabled, unsupported
	Support   platform.Support   `json:"support"`
	Reason    string             `json:"reason,omitempty"`
	Requires  []string           `json:"requires,omitempty"`
	StartChat platform.StartChat `json:"start_chat"`
	Webview   bool               `json:"webview,omitempty"`
	Flows     []bridge.Flow      `json:"flows"`
	Logins    []bridge.Login     `json:"logins"`
	Features  *bridge.Features   `json:"features,omitempty"`
	Error     string             `json:"error,omitempty"`
}

func (s *Server) mxid(r *http.Request) string { return identity.MXID(accountOf(r), s.Hub.Server) }

// GET /platforms
//
// Every network the gateway knows, whether the container runs it, and — for
// the ones that are up — the login flows and this person's accounts on it.
// One call is enough to draw the "connected messengers" screen.
func (s *Server) platforms(w http.ResponseWriter, r *http.Request) {
	all := platform.All()
	views := make([]platformView, len(all))
	var wg sync.WaitGroup
	for i, a := range all {
		spec := a.Spec()
		v := platformView{ID: spec.ID, Name: spec.Name, Support: spec.Support, Reason: spec.Reason, Requires: spec.Requires,
			StartChat: spec.StartChat, Webview: spec.Webview, Flows: []bridge.Flow{}, Logins: []bridge.Login{}}
		switch {
		case spec.Support == platform.Unsupported:
			v.State = "unsupported"
		default:
			if _, on := s.Live.Provisioner(spec.ID); !on {
				v.State = "disabled"
			}
		}
		views[i] = v
		if v.State != "" {
			continue
		}
		wg.Add(1)
		go func(i int, a platform.Adapter) {
			defer wg.Done()
			p, _ := s.Live.Provisioner(a.Spec().ID)
			ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
			defer cancel()
			v := &views[i]
			if err := p.Ready(ctx); err != nil {
				v.State = "down"
				return
			}
			st, err := p.Status(ctx, s.mxid(r))
			if err != nil {
				v.State, v.Error = "error", "the bridge did not answer"
				return
			}
			f := p.Features()
			v.State, v.Flows, v.Logins, v.Features = "up", a.FilterFlows(st.Flows), st.Logins, &f
		}(i, a)
	}
	wg.Wait()
	write(w, http.StatusOK, map[string]any{"platforms": views})
}

// GET /logins — the person's accounts on every network that is up.
func (s *Server) logins(w http.ResponseWriter, r *http.Request) {
	type row struct {
		Platform string `json:"platform"`
		bridge.Login
	}
	out := []row{}
	var mu sync.Mutex
	var wg sync.WaitGroup
	for _, id := range s.Live.Enabled() {
		p, _ := s.Live.Provisioner(id)
		wg.Add(1)
		go func(id string) {
			defer wg.Done()
			ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
			defer cancel()
			if st, err := p.Status(ctx, s.mxid(r)); err == nil {
				mu.Lock()
				for _, l := range st.Logins {
					out = append(out, row{Platform: id, Login: l})
				}
				mu.Unlock()
			}
		}(id)
	}
	wg.Wait()
	write(w, http.StatusOK, map[string]any{"logins": out})
}

// provisioner finds the bridge of a platform the person may use.
func (s *Server) provisioner(id string) (bridge.Provisioner, platform.Adapter, error) {
	a, ok := platform.Get(id)
	if !ok {
		return nil, nil, &bridge.Error{Status: http.StatusNotFound, Code: "unknown_platform", Message: "no such messenger"}
	}
	p, on := s.Live.Provisioner(id)
	if !on {
		return nil, nil, &bridge.Error{Status: http.StatusConflict, Code: "platform_disabled", Message: a.Spec().Name + " is not enabled on this server"}
	}
	return p, a, nil
}

// stepOut is a login step with its process id made unique across networks.
type stepOut struct {
	Platform string       `json:"platform"`
	Step     *bridge.Step `json:"step"`
}

func combine(platformID, process string) string { return platformID + "." + process }

func split(id string) (platformID, process string, ok bool) {
	platformID, process, ok = strings.Cut(id, ".")
	return platformID, process, ok && platformID != "" && process != ""
}

// POST /logins/start {"platform": "telegram", "flow": "phone"}
func (s *Server) loginStart(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Platform string `json:"platform"`
		Flow     string `json:"flow"`
	}
	if !decode(w, r, &in) {
		return
	}
	p, a, err := s.provisioner(in.Platform)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if in.Flow == "" {
		failCode(w, http.StatusBadRequest, "bad_request", "choose how to log in")
		return
	}
	hidden := true
	for _, f := range a.FilterFlows([]bridge.Flow{{ID: in.Flow}}) {
		hidden = f.ID != in.Flow
	}
	if hidden {
		failCode(w, http.StatusBadRequest, "bad_request", "that way of logging in is not offered")
		return
	}
	step, err := p.StartLogin(r.Context(), s.mxid(r), in.Flow)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	step.ProcessID = combine(in.Platform, step.ProcessID)
	s.procs.add(step.ProcessID, accountOf(r))
	write(w, http.StatusOK, stepOut{Platform: in.Platform, Step: step})
}

// POST /logins/{process}/step {"step_id": "...", "type": "user_input", "data": {...}}
func (s *Server) loginStep(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("process")
	platformID, process, ok := split(id)
	if !ok || !s.procs.owns(id, accountOf(r)) {
		failCode(w, http.StatusNotFound, "no_such_login", "that login is not in progress")
		return
	}
	var in struct {
		StepID string          `json:"step_id"`
		Type   string          `json:"type"`
		Data   json.RawMessage `json:"data"`
	}
	if !decode(w, r, &in) {
		return
	}
	if in.StepID == "" || in.Type == "" {
		failCode(w, http.StatusBadRequest, "bad_request", "step_id and type are required")
		return
	}
	p, _, err := s.provisioner(platformID)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	step, err := p.SubmitStep(r.Context(), s.mxid(r), process, in.StepID, in.Type, in.Data)
	if err != nil {
		// A failed step ends the login (the bridge says so too): forget it.
		s.procs.drop(id)
		fail(w, err, s.Log)
		return
	}
	step.ProcessID = id
	if step.Type == "complete" {
		s.procs.drop(id)
	}
	write(w, http.StatusOK, stepOut{Platform: platformID, Step: step})
}

// POST /logins/{process}/cancel
func (s *Server) loginCancel(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("process")
	platformID, process, ok := split(id)
	if !ok || !s.procs.owns(id, accountOf(r)) {
		write(w, http.StatusOK, map[string]any{"ok": true}) // nothing in progress: already as wanted
		return
	}
	p, _, err := s.provisioner(platformID)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	s.procs.drop(id)
	if err := p.CancelLogin(r.Context(), s.mxid(r), process); err != nil {
		var be *bridge.Error
		if !errors.As(err, &be) || be.Status != http.StatusNotFound {
			fail(w, err, s.Log)
			return
		}
	}
	write(w, http.StatusOK, map[string]any{"ok": true})
}

// DELETE /logins/{platform}/{login}
func (s *Server) logout(w http.ResponseWriter, r *http.Request) {
	p, _, err := s.provisioner(r.PathValue("platform"))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if err := p.Logout(r.Context(), s.mxid(r), r.PathValue("login")); err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"ok": true})
}

// GET /contacts?platform=telegram&login=...
func (s *Server) contacts(w http.ResponseWriter, r *http.Request) {
	p, _, err := s.provisioner(r.URL.Query().Get("platform"))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	list, err := p.Contacts(r.Context(), s.mxid(r), r.URL.Query().Get("login"))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	s.shapeContacts(list)
	write(w, http.StatusOK, map[string]any{"contacts": list})
}

// POST /search {"platform": "...", "login": "...", "query": "..."}
func (s *Server) search(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Platform, Login, Query string
	}
	var raw struct {
		Platform string `json:"platform"`
		Login    string `json:"login"`
		Query    string `json:"query"`
	}
	if !decode(w, r, &raw) {
		return
	}
	in.Platform, in.Login, in.Query = raw.Platform, raw.Login, strings.TrimSpace(raw.Query)
	if in.Query == "" {
		failCode(w, http.StatusBadRequest, "bad_request", "what are you looking for?")
		return
	}
	p, _, err := s.provisioner(in.Platform)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	list, err := p.Search(r.Context(), s.mxid(r), in.Login, in.Query)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	s.shapeContacts(list)
	write(w, http.StatusOK, map[string]any{"results": list})
}

// shapeContacts hides the homeserver: avatars become gateway media tokens and
// Matrix ids stay server-side.
func (s *Server) shapeContacts(list []bridge.Contact) {
	for i := range list {
		if strings.HasPrefix(list[i].Avatar, "mxc://") {
			list[i].Avatar = "media/" + unified.MediaToken(list[i].Avatar)
		}
		list[i].MXID, list[i].DMRoom = "", ""
	}
}

// POST /chats/dm {"platform": "...", "login": "...", "identifier": "..."}
//
// Starts (or finds) a one-to-one chat. What a person types is made into what
// that network resolves by the platform's own adapter.
func (s *Server) createDM(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Platform   string `json:"platform"`
		Login      string `json:"login"`
		Identifier string `json:"identifier"`
	}
	if !decode(w, r, &in) {
		return
	}
	p, a, err := s.provisioner(in.Platform)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if !a.Spec().StartChat.Supported {
		fail(w, platform.ErrNoChatStart, s.Log)
		return
	}
	ident, err := a.NormalizeIdentifier(in.Identifier)
	if err != nil {
		failCode(w, http.StatusBadRequest, "bad_identifier", err.Error())
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	c, err := p.CreateDM(r.Context(), s.mxid(r), in.Login, ident)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if c.DMRoom == "" {
		failCode(w, http.StatusBadGateway, "no_chat", "the network did not open a chat")
		return
	}
	chatID := unified.ChatID(c.DMRoom)
	chat, err := u.WaitChat(r.Context(), chatID, s.DMWait)
	if err != nil {
		// The bridge made it; the person will see it in a moment.
		write(w, http.StatusAccepted, map[string]any{"chat_id": chatID, "pending": true})
		return
	}
	write(w, http.StatusOK, map[string]any{"chat_id": chatID, "chat": chat})
}
