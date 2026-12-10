// Package api is the gateway's HTTP surface: the one unified API the Flutter
// client uses for every messenger.
//
// Everything except /session and /health needs a gateway session, which a
// client earns by proving its Decillion identity. The bridges' secrets and
// the homeserver's tokens never appear in any answer.
package api

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
	"github.com/keyhmoham/aseman/gateway/internal/hub"
	"github.com/keyhmoham/aseman/gateway/internal/identity"
	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/plugins"
)

// Prefix is where nginx mounts the gateway.
const Prefix = "/_aseman/v1"

// Verifier proves a Decillion identity.
type Verifier interface {
	Verify(ctx context.Context, p identity.Proof) (string, error)
}

// Server is the HTTP API.
type Server struct {
	Sessions *identity.Sessions
	Verifier Verifier
	Hub      *hub.Hub
	Live     *platform.Live
	Log      *slog.Logger
	// Allowed restricts sign-in to these accounts when set.
	Allowed map[string]bool
	gt      groupTypeCache

	// DMWait is how long a new chat is waited for after a bridge made it.
	DMWait time.Duration
	// Plugins are the messenger plugins served to the app (nil: none).
	Plugins *plugins.Registry
	// StepWait is the longest one request waits for a login step. A step that takes
	// longer (a person typing a code on their phone) is answered "pending" and asked
	// again, so no single request has to outlive a proxy or a backgrounded browser tab.
	StepWait time.Duration

	// BalePay sells credits through a Bale bot (nil: not set up on this server).
	BalePay BalePayments

	limiter    *limiter
	payLimiter *limiter
	procs      *procs
}

// New wires a server.
func New(s *Server) *Server {
	if s.Log == nil {
		s.Log = slog.Default()
	}
	if s.DMWait <= 0 {
		s.DMWait = 15 * time.Second
	}
	if s.StepWait <= 0 {
		s.StepWait = 25 * time.Second
	}
	s.limiter = newLimiter(30, time.Minute)
	s.payLimiter = newLimiter(10, time.Minute)
	s.procs = &procs{m: map[string]*procEntry{}}
	return s
}

type ctxKey int

const accountKey ctxKey = 1

// ChatWriters are the routes that write into a chat, and so reach a remote
// network. This list is the whole of the ways anything gets sent: an agent's
// work is stored by Decillion and never goes through here. A test pins it, so
// a new way to write to a chat cannot be added without noticing.
var ChatWriters = []string{
	"POST /chats/{chat}/messages",
	"POST /chats/{chat}/media",
	"DELETE /chats/{chat}/messages/{event}",
	"PUT /chats/{chat}/messages/{event}/reactions/{key}",
	"DELETE /chats/{chat}/messages/{event}/reactions/{key}",
	"POST /chats/{chat}/polls",
	"PUT /chats/{chat}/polls/{event}/vote",
}

type routeDef struct {
	pattern string
	handler http.HandlerFunc
}

// routes lists every route of the API with its handler (already protected).
func (s *Server) routes() []routeDef {
	authed := func(h http.HandlerFunc) http.HandlerFunc { return s.auth(h, false) }
	return []routeDef{
		{"GET /health", s.health},
		{"POST /session", s.session},

		{"GET /platforms", authed(s.platforms)},
		{"POST /platforms/{id}/sync", authed(s.syncPlatform)},
		{"GET /plugins", authed(s.pluginList)},
		{"GET /plugins/{id}/main.js", authed(s.pluginCode)},
		{"GET /logins", authed(s.logins)},
		{"POST /logins/start", authed(s.loginStart)},
		{"POST /logins/{process}/step", authed(s.loginStep)},
		{"POST /logins/{process}/cancel", authed(s.loginCancel)},
		{"DELETE /logins/{platform}/{login}", authed(s.logout)},
		{"GET /contacts", authed(s.contacts)},
		{"POST /search", authed(s.search)},
		{"POST /chats/dm", authed(s.createDM)},

		{"GET /chats", authed(s.chats)},
		{"GET /chats/{chat}", authed(s.chat)},
		{"GET /chats/{chat}/messages", authed(s.history)},
		{"POST /chats/{chat}/messages", authed(s.send)},
		{"POST /chats/{chat}/media", authed(s.sendMedia)},
		{"DELETE /chats/{chat}/messages/{event}", authed(s.deleteMessage)},
		{"PUT /chats/{chat}/messages/{event}/reactions/{key}", authed(s.react(true))},
		{"DELETE /chats/{chat}/messages/{event}/reactions/{key}", authed(s.react(false))},
		{"POST /chats/{chat}/polls", authed(s.startPoll)},
		{"PUT /chats/{chat}/polls/{event}/vote", authed(s.vote)},
		{"PUT /chats/{chat}/read", authed(s.read)},
		{"PUT /chats/{chat}/typing", authed(s.typing)},
		{"PUT /chats/{chat}/agent-access", authed(s.agentAccess)},

		{"GET /groups/types", authed(s.groupTypes)},
		{"POST /groups/resolve", authed(s.groupResolve)},
		{"POST /groups", authed(s.createGroup)},
		{"POST /uploads/avatar", authed(s.uploadAvatar)},
		{"GET /chats/{chat}/group", authed(s.group)},
		{"PATCH /chats/{chat}/group", authed(s.editGroup)},
		{"POST /chats/{chat}/members", authed(s.addMember)},
		{"DELETE /chats/{chat}/members/{user}", authed(s.removeMember)},
		{"PUT /chats/{chat}/members/{user}/role", authed(s.setRole)},
		{"POST /chats/{chat}/leave", authed(s.leaveGroup)},

		// Media may be asked for by an <img> that cannot send headers, so it
		// also accepts the session in the query.
		{"GET /media/{token}", s.auth(s.media, true)},
		{"GET /events", authed(s.events)},

		{"GET /payments/bale", authed(s.balePayInfo)},
		{"POST /payments/bale/checkout", authed(s.balePayCheckout)},
		{"GET /payments/bale/{id}", authed(s.balePayStatus)},
	}
}

// Handler returns the API's handler.
func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	for _, r := range s.routes() {
		method, path, _ := strings.Cut(r.pattern, " ")
		mux.HandleFunc(method+" "+Prefix+path, r.handler)
	}
	return s.wrap(mux)
}

// wrap adds the protections every answer gets.
func (s *Server) wrap(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("X-Content-Type-Options", "nosniff")
		h.Set("Referrer-Policy", "no-referrer")
		h.Set("Cache-Control", "no-store")
		defer func() {
			if v := recover(); v != nil {
				fail(w, fmt.Errorf("panic in %s %s: %v", r.Method, r.URL.Path, v), s.Log)
			}
		}()
		next.ServeHTTP(w, r)
	})
}

// auth requires a valid session. When queryToken is set, ?token= is also
// accepted (and only then).
func (s *Server) auth(next http.HandlerFunc, queryToken bool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		tok := strings.TrimSpace(strings.TrimPrefix(r.Header.Get("Authorization"), "Bearer "))
		if tok == "" && queryToken {
			tok = r.URL.Query().Get("token")
		}
		account, err := s.Sessions.Check(tok)
		if err != nil {
			fail(w, err, s.Log)
			return
		}
		if len(s.Allowed) > 0 && !s.Allowed[account] {
			fail(w, errForbidden, s.Log)
			return
		}
		next(w, r.WithContext(context.WithValue(r.Context(), accountKey, account)))
	}
}

func accountOf(r *http.Request) string { a, _ := r.Context().Value(accountKey).(string); return a }

// user returns the caller's hub once their chats have loaded.
func (s *Server) user(r *http.Request) (*hub.User, error) {
	u, err := s.Hub.User(r.Context(), accountOf(r))
	if err != nil {
		return nil, err
	}
	ctx, cancel := context.WithTimeout(r.Context(), 25*time.Second)
	defer cancel()
	if err := u.Ready(ctx); err != nil {
		return nil, err
	}
	return u, nil
}

// ---- JSON helpers ----------------------------------------------------------

const maxJSON = 1 << 20

func decode(w http.ResponseWriter, r *http.Request, into any) bool {
	r.Body = http.MaxBytesReader(w, r.Body, maxJSON)
	dec := json.NewDecoder(r.Body)
	if err := dec.Decode(into); err != nil && !errors.Is(err, io.EOF) {
		failCode(w, http.StatusBadRequest, "bad_request", "the request body is not valid JSON")
		return false
	}
	return true
}

func write(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}

type apiError struct {
	Code    string `json:"code"`
	Message string `json:"message"`
	Source  string `json:"source,omitempty"`
}

func failCode(w http.ResponseWriter, status int, code, msg string) {
	write(w, status, map[string]any{"error": apiError{Code: code, Message: msg}})
}

var errForbidden = errors.New("forbidden")

// newRef makes a short reference for one unexpected error.
func newRef() string {
	b := make([]byte, 4)
	if _, err := rand.Read(b); err != nil {
		return "unknown"
	}
	return hex.EncodeToString(b)
}

// isCredentialFault says whether a bridge's refusal is about the gateway's own
// secret or permissions (its authentication codes) and so is a fault in the setup.
// Any other 401/403 (a login the network refused, "too many logins") is about
// what the person did, and is passed on in the bridge's words.
func isCredentialFault(code string) bool {
	switch code {
	case "M_UNKNOWN_TOKEN", "M_MISSING_TOKEN", "M_FORBIDDEN", "M_UNAUTHORIZED":
		return true
	}
	return false
}

// fail turns any error into an answer. A bridge's own error is passed on
// with its code, because that is what tells a person why a login failed.
func fail(w http.ResponseWriter, err error, log *slog.Logger) {
	var be *bridge.Error
	var me *matrix.Error
	var refused *hub.RefusedError
	switch {
	case errors.Is(err, identity.ErrExpired):
		failCode(w, http.StatusUnauthorized, "session_expired", "your session has expired")
	case errors.Is(err, identity.ErrBadSession):
		failCode(w, http.StatusUnauthorized, "unauthenticated", "sign in first")
	case errors.Is(err, identity.ErrInvalidProof):
		failCode(w, http.StatusUnauthorized, "invalid_proof", "your sign-in could not be checked")
	case errors.Is(err, identity.ErrNotAPerson):
		failCode(w, http.StatusForbidden, "not_a_person", err.Error())
	case errors.Is(err, identity.ErrNodeUnreachable):
		failCode(w, http.StatusBadGateway, "node_unreachable", "the Decillion node could not be reached")
	case errors.Is(err, errForbidden):
		failCode(w, http.StatusForbidden, "forbidden", "this gateway is not open to your account")
	case errors.Is(err, hub.ErrNoSuchChat):
		failCode(w, http.StatusNotFound, "no_such_chat", "no such chat")
	case errors.Is(err, hub.ErrNotReady):
		failCode(w, http.StatusServiceUnavailable, "loading", "your chats are still loading, try again in a moment")
	case errors.Is(err, hub.ErrEmpty), errors.Is(err, hub.ErrBadTxn), errors.Is(err, hub.ErrUnknownKind):
		failCode(w, http.StatusBadRequest, "bad_request", err.Error())
	case errors.Is(err, hub.ErrTooLong), errors.Is(err, hub.ErrFileTooBig):
		failCode(w, http.StatusRequestEntityTooLarge, "too_large", err.Error())
	case errors.Is(err, hub.ErrNotAllowed):
		failCode(w, http.StatusUnprocessableEntity, "not_supported_here", err.Error())
	case errors.Is(err, hub.ErrNotGroup), errors.Is(err, hub.ErrNoSuchMember), errors.Is(err, hub.ErrEmptyName), errors.Is(err, hub.ErrBadTarget):
		failCode(w, http.StatusBadRequest, "bad_request", err.Error())
	case errors.Is(err, hub.ErrNoPower):
		failCode(w, http.StatusForbidden, "not_allowed_in_group", err.Error())
	case errors.As(err, &refused):
		failCode(w, http.StatusUnprocessableEntity, "network_refused", refused.Error())
	case errors.Is(err, hub.ErrNotYours):
		failCode(w, http.StatusForbidden, "not_yours", err.Error())
	case errors.Is(err, bridge.ErrUnsupported):
		failCode(w, http.StatusNotImplemented, "unsupported", "this network does not offer that")
	case errors.Is(err, platform.ErrEmptyIdentifier), errors.Is(err, platform.ErrNoChatStart):
		failCode(w, http.StatusBadRequest, "bad_request", err.Error())
	case errors.As(err, &be):
		// A bridge that refuses our own credentials is a setup fault, not the
		// person's: do not show them as theirs.
		if (be.Status == http.StatusUnauthorized || be.Status == http.StatusForbidden) && isCredentialFault(be.Code) {
			log.Error("a bridge refused the gateway's credentials", "code", be.Code)
			failCode(w, http.StatusBadGateway, "bridge_misconfigured", "the bridge is not set up correctly")
			return
		}
		st := be.Status
		if st < 400 || st > 599 {
			st = http.StatusBadGateway
		}
		write(w, st, map[string]any{"error": apiError{Code: be.Code, Message: be.Message, Source: "bridge"}})
	case errors.As(err, &me):
		switch me.Code {
		case "M_LIMIT_EXCEEDED":
			failCode(w, http.StatusTooManyRequests, "rate_limited", "slow down a little")
		case "M_FORBIDDEN":
			failCode(w, http.StatusForbidden, "forbidden", "that is not allowed in this chat")
		case "M_TOO_LARGE":
			failCode(w, http.StatusRequestEntityTooLarge, "too_large", "that file is too large")
		default:
			log.Warn("homeserver error", "code", me.Code, "status", me.Status, "message", me.Message)
			failCode(w, http.StatusBadGateway, "homeserver_error", "the message server could not do that")
		}
	case errors.Is(err, context.DeadlineExceeded), errors.Is(err, context.Canceled):
		failCode(w, http.StatusGatewayTimeout, "timeout", "that took too long")
	default:
		// The person gets a short reference, the log gets the same reference and the real
		// cause, so a report of "something went wrong" can be matched to what happened.
		ref := newRef()
		log.Error("unexpected error", "ref", ref, "error", err)
		failCode(w, http.StatusInternalServerError, "internal", "something went wrong on the server (reference "+ref+")")
	}
}

// ---- small helpers ---------------------------------------------------------

// remoteIP is the caller's address as nginx reports it; only a loopback peer
// (nginx) is trusted to say so.
func remoteIP(r *http.Request) string {
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		host = r.RemoteAddr
	}
	if ip := net.ParseIP(host); ip != nil && ip.IsLoopback() {
		if real := strings.TrimSpace(r.Header.Get("X-Real-IP")); real != "" {
			return real
		}
	}
	return host
}

type limiter struct {
	mu    sync.Mutex
	max   int
	every time.Duration
	hits  map[string][]time.Time
}

func newLimiter(max int, every time.Duration) *limiter {
	return &limiter{max: max, every: every, hits: map[string][]time.Time{}}
}

func (l *limiter) allow(key string) bool {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := time.Now()
	recent := l.hits[key][:0]
	for _, t := range l.hits[key] {
		if now.Sub(t) < l.every {
			recent = append(recent, t)
		}
	}
	if len(recent) >= l.max {
		l.hits[key] = recent
		return false
	}
	l.hits[key] = append(recent, now)
	if len(l.hits) > 4096 { // bound memory under a flood of distinct addresses
		for k, v := range l.hits {
			if len(v) == 0 || now.Sub(v[len(v)-1]) >= l.every {
				delete(l.hits, k)
			}
		}
	}
	return true
}

// procs remembers which person started which login process, the last step it
// showed, and the step calls that are under way. A step runs on its own context,
// not the request's: the request that asked for it may end (a proxy's timeout, a
// phone's browser put in the background) and the person asks again for the answer.
type procs struct {
	mu sync.Mutex
	m  map[string]*procEntry
}

type procEntry struct {
	account string
	expires time.Time
	last    *bridge.Step
	calls   map[string]*stepCall
}

// stepCall is one call to a bridge for a login step.
type stepCall struct {
	done   chan struct{}
	step   *bridge.Step
	err    error
	cancel context.CancelFunc
}

const procTTL = 40 * time.Minute

// stepCallLimit is how long a bridge is given for one step.
const stepCallLimit = 30 * time.Minute

func (p *procs) add(id, account string) {
	p.mu.Lock()
	defer p.mu.Unlock()
	now := time.Now()
	for k, v := range p.m {
		if now.After(v.expires) {
			v.cancelAll()
			delete(p.m, k)
		}
	}
	p.m[id] = &procEntry{account: account, expires: now.Add(procTTL), calls: map[string]*stepCall{}}
}

func (e *procEntry) cancelAll() {
	for _, c := range e.calls {
		c.cancel()
	}
}

func (p *procs) owns(id, account string) bool {
	p.mu.Lock()
	defer p.mu.Unlock()
	e, ok := p.m[id]
	return ok && e.account == account && time.Now().Before(e.expires)
}

// drop forgets a login and stops anything still waiting for it.
func (p *procs) drop(id string) {
	p.mu.Lock()
	defer p.mu.Unlock()
	if e, ok := p.m[id]; ok {
		e.cancelAll()
		delete(p.m, id)
	}
}

// setLast remembers the step the person is looking at.
func (p *procs) setLast(id string, st *bridge.Step) {
	p.mu.Lock()
	defer p.mu.Unlock()
	if e, ok := p.m[id]; ok {
		e.last = st
	}
}

func (p *procs) last(id string) *bridge.Step {
	p.mu.Lock()
	defer p.mu.Unlock()
	if e, ok := p.m[id]; ok {
		return e.last
	}
	return nil
}

// call returns the call under way for key, or starts run for it. Asking again
// for the same key joins the same call, so a request that ended and is repeated
// does not do the step twice.
func (p *procs) call(id, key string, run func(ctx context.Context) (*bridge.Step, error)) *stepCall {
	p.mu.Lock()
	defer p.mu.Unlock()
	e, ok := p.m[id]
	if !ok {
		return nil
	}
	if c, ok := e.calls[key]; ok {
		return c
	}
	ctx, cancel := context.WithTimeout(context.Background(), stepCallLimit)
	c := &stepCall{done: make(chan struct{}), cancel: cancel}
	e.calls[key] = c
	go func() {
		defer close(c.done)
		defer cancel()
		c.step, c.err = run(ctx)
	}()
	return c
}

// forget removes a call whose answer was handed over.
func (p *procs) forget(id, key string) {
	p.mu.Lock()
	defer p.mu.Unlock()
	if e, ok := p.m[id]; ok {
		delete(e.calls, key)
	}
}
