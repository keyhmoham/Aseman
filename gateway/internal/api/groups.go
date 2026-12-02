package api

import (
	"errors"
	"io"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
	"github.com/keyhmoham/aseman/gateway/internal/hub"
	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// GroupWriters are the group routes. Like ChatWriters they reach a remote network (a name, a
// member, a role is changed there), so a test pins them and nothing agent-driven may use them.
var GroupWriters = []string{
	"POST /groups",
	"POST /uploads/avatar",
	"PATCH /chats/{chat}/group",
	"POST /chats/{chat}/members",
	"DELETE /chats/{chat}/members/{user}",
	"PUT /chats/{chat}/members/{user}/role",
	"POST /chats/{chat}/leave",
}

// groupTypeCache keeps what a bridge says it can create: it is fixed for as long as the bridge runs.
type groupTypeCache struct {
	mu sync.Mutex
	m  map[string]groupTypeEntry
}

type groupTypeEntry struct {
	types []bridge.GroupType
	at    time.Time
}

const groupTypeTTL = 10 * time.Minute

// GET /groups/types?platform=whatsapp: what groups the network can create, as its bridge says.
func (s *Server) groupTypes(w http.ResponseWriter, r *http.Request) {
	id := r.URL.Query().Get("platform")
	p, a, err := s.provisioner(id)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	s.gt.mu.Lock()
	e, ok := s.gt.m[id]
	s.gt.mu.Unlock()
	if !ok || time.Since(e.at) > groupTypeTTL {
		types, err := p.GroupTypes(r.Context(), s.mxid(r))
		if err != nil && !errors.Is(err, bridge.ErrUnsupported) {
			fail(w, err, s.Log)
			return
		}
		if types == nil {
			types = []bridge.GroupType{}
		}
		e = groupTypeEntry{types: types, at: time.Now()}
		s.gt.mu.Lock()
		if s.gt.m == nil {
			s.gt.m = map[string]groupTypeEntry{}
		}
		s.gt.m[id] = e
		s.gt.mu.Unlock()
	}
	write(w, http.StatusOK, map[string]any{"platform": id, "name": a.Spec().Name, "types": e.types, "manage": a.Spec().Groups})
}

// POST /groups/resolve {platform, login, identifier}: who an identifier names, to add them to a group.
func (s *Server) groupResolve(w http.ResponseWriter, r *http.Request) {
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
	ident, err := a.NormalizeIdentifier(in.Identifier)
	if err != nil {
		failCode(w, http.StatusBadRequest, "bad_identifier", err.Error())
		return
	}
	c, err := p.Resolve(r.Context(), s.mxid(r), in.Login, ident)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"contact": c})
}

// maxAvatar bounds a group picture.
const maxAvatar = 5 << 20

var avatarTypes = map[string]bool{"image/png": true, "image/jpeg": true, "image/webp": true, "image/gif": true}

// POST /uploads/avatar: a picture for a group, stored on the homeserver; the answer is the address
// to hand back when creating or editing the group.
func (s *Server) uploadAvatar(w http.ResponseWriter, r *http.Request) {
	ct := strings.ToLower(strings.TrimSpace(strings.SplitN(r.Header.Get("Content-Type"), ";", 2)[0]))
	if !avatarTypes[ct] {
		failCode(w, http.StatusUnsupportedMediaType, "bad_picture", "use a PNG, JPEG, WebP or GIF picture")
		return
	}
	if r.ContentLength <= 0 {
		failCode(w, http.StatusLengthRequired, "length_required", "send the picture with its length")
		return
	}
	if r.ContentLength > maxAvatar {
		failCode(w, http.StatusRequestEntityTooLarge, "too_large", "that picture is too large (5 MB at most)")
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	mxc, err := u.UploadAvatar(r.Context(), ct, "avatar", r.ContentLength, io.LimitReader(r.Body, maxAvatar))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	write(w, http.StatusOK, map[string]any{"mxc": mxc})
}

// POST /groups: create a group on a network.
func (s *Server) createGroup(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Platform     string   `json:"platform"`
		Login        string   `json:"login"`
		Type         string   `json:"type"`
		Name         string   `json:"name"`
		Topic        string   `json:"topic"`
		Username     string   `json:"username"`
		AvatarMXC    string   `json:"avatar_mxc"`
		Participants []string `json:"participants"`
		DisappearMS  int64    `json:"disappear_ms"`
	}
	if !decode(w, r, &in) {
		return
	}
	p, a, err := s.provisioner(in.Platform)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if len(in.Participants) > 1000 {
		failCode(w, http.StatusBadRequest, "bad_request", "too many people")
		return
	}
	if in.AvatarMXC != "" && !strings.HasPrefix(in.AvatarMXC, "mxc://") {
		failCode(w, http.StatusBadRequest, "bad_request", "the picture is not one this server stored")
		return
	}
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	req := bridge.GroupRequest{Type: in.Type, Name: strings.TrimSpace(in.Name), Topic: strings.TrimSpace(in.Topic), Avatar: in.AvatarMXC,
		Username: strings.TrimSpace(in.Username), Participants: in.Participants, DisappearMS: in.DisappearMS}
	if req.Type == "" {
		req.Type = "group"
	}
	res, err := p.CreateGroup(r.Context(), s.mxid(r), in.Login, req)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if res.MXID == "" {
		failCode(w, http.StatusBadGateway, "no_chat", "the network did not open the group")
		return
	}
	chatID := unified.ChatID(res.MXID)
	out := map[string]any{"chat_id": chatID, "platform": a.Spec().ID}
	if len(res.Failed) > 0 {
		out["failed"] = res.Failed
	}
	chat, err := u.WaitChat(r.Context(), chatID, s.DMWait)
	if err != nil {
		out["pending"] = true
		write(w, http.StatusAccepted, out)
		return
	}
	out["chat"] = chat
	write(w, http.StatusOK, out)
}

// groupFor loads a chat's group details and the network's side of what can be done.
func (s *Server) groupFor(r *http.Request) (*hub.User, *unified.GroupInfo, platform.GroupSupport, error) {
	u, err := s.user(r)
	if err != nil {
		return nil, nil, platform.GroupSupport{}, err
	}
	chat, err := u.Chat(r.PathValue("chat"))
	if err != nil {
		return nil, nil, platform.GroupSupport{}, err
	}
	var support platform.GroupSupport
	if a, ok := platform.Get(chat.Platform); ok {
		support = a.Spec().Groups
	}
	info, err := u.GroupInfo(r.Context(), r.PathValue("chat"))
	if err != nil {
		return nil, nil, platform.GroupSupport{}, err
	}
	return u, info, support, nil
}

// narrow keeps what the person may do only where the network's bridge takes it too.
func narrow(info *unified.GroupInfo, g platform.GroupSupport) map[string]bool {
	for i := range info.Members {
		m := &info.Members[i]
		m.CanRemove = m.CanRemove && g.Kick
		m.CanSetRole = m.CanSetRole && g.Roles
	}
	return map[string]bool{
		"rename": info.Can.Rename && g.Rename,
		"topic":  info.Can.Topic && g.Topic,
		"avatar": info.Can.Avatar && g.Avatar,
		"invite": info.Can.Invite && g.Invite,
		"kick":   info.Can.Kick && g.Kick,
		"roles":  info.Can.Roles && g.Roles,
		"leave":  g.Leave,
	}
}

// GET /chats/{chat}/group: the group's details, members and what the person may do.
func (s *Server) group(w http.ResponseWriter, r *http.Request) {
	_, info, support, err := s.groupFor(r)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	can := narrow(info, support)
	write(w, http.StatusOK, map[string]any{"group": info, "can": can, "manage": support})
}

// require fails when the network's bridge does not take a change.
func (s *Server) require(w http.ResponseWriter, ok func(platform.GroupSupport) bool, r *http.Request) (*hub.User, bool) {
	u, err := s.user(r)
	if err != nil {
		fail(w, err, s.Log)
		return nil, false
	}
	chat, err := u.Chat(r.PathValue("chat"))
	if err != nil {
		fail(w, err, s.Log)
		return nil, false
	}
	a, found := platform.Get(chat.Platform)
	if !found || !ok(a.Spec().Groups) {
		name := chat.Platform
		if found {
			name = a.Spec().Name
		}
		failCode(w, http.StatusUnprocessableEntity, "not_supported_here", name+" does not let Aseman do that to a group")
		return nil, false
	}
	return u, true
}

func answer(w http.ResponseWriter, o hub.Outcome) { write(w, http.StatusOK, o) }

// PATCH /chats/{chat}/group {name?, topic?, avatar_mxc?}
func (s *Server) editGroup(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Name      *string `json:"name"`
		Topic     *string `json:"topic"`
		AvatarMXC string  `json:"avatar_mxc"`
	}
	if !decode(w, r, &in) {
		return
	}
	if in.AvatarMXC != "" && !strings.HasPrefix(in.AvatarMXC, "mxc://") {
		failCode(w, http.StatusBadRequest, "bad_request", "the picture is not one this server stored")
		return
	}
	u, ok := s.require(w, func(g platform.GroupSupport) bool {
		return (in.Name == nil || g.Rename) && (in.Topic == nil || g.Topic) && (in.AvatarMXC == "" || g.Avatar)
	}, r)
	if !ok {
		return
	}
	o, err := u.EditGroup(r.Context(), r.PathValue("chat"), hub.GroupEdit{Name: in.Name, Topic: in.Topic, AvatarMXC: in.AvatarMXC})
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	answer(w, o)
}

// POST /chats/{chat}/members {user}
func (s *Server) addMember(w http.ResponseWriter, r *http.Request) {
	var in struct {
		User string `json:"user"`
	}
	if !decode(w, r, &in) {
		return
	}
	u, ok := s.require(w, func(g platform.GroupSupport) bool { return g.Invite }, r)
	if !ok {
		return
	}
	o, err := u.AddMember(r.Context(), r.PathValue("chat"), in.User)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	answer(w, o)
}

// DELETE /chats/{chat}/members/{user}
func (s *Server) removeMember(w http.ResponseWriter, r *http.Request) {
	u, ok := s.require(w, func(g platform.GroupSupport) bool { return g.Kick }, r)
	if !ok {
		return
	}
	o, err := u.RemoveMember(r.Context(), r.PathValue("chat"), r.PathValue("user"))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	answer(w, o)
}

// PUT /chats/{chat}/members/{user}/role {role: "admin"|"member"}
func (s *Server) setRole(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Role string `json:"role"`
	}
	if !decode(w, r, &in) {
		return
	}
	if in.Role != "admin" && in.Role != "member" {
		failCode(w, http.StatusBadRequest, "bad_request", `the role is "admin" or "member"`)
		return
	}
	u, ok := s.require(w, func(g platform.GroupSupport) bool { return g.Roles }, r)
	if !ok {
		return
	}
	o, err := u.SetRole(r.Context(), r.PathValue("chat"), r.PathValue("user"), in.Role == "admin")
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	answer(w, o)
}

// POST /chats/{chat}/leave
func (s *Server) leaveGroup(w http.ResponseWriter, r *http.Request) {
	u, ok := s.require(w, func(g platform.GroupSupport) bool { return g.Leave }, r)
	if !ok {
		return
	}
	o, err := u.LeaveGroup(r.Context(), r.PathValue("chat"))
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	answer(w, o)
}
