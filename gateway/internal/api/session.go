package api

import (
	"net/http"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/identity"
)

// GET /health — for the container's own checks. It says nothing about people.
func (s *Server) health(w http.ResponseWriter, r *http.Request) {
	write(w, http.StatusOK, map[string]any{"status": "ok", "bridges": s.Live.Enabled()})
}

// POST /session {"proof": {authorization, nonce, timestamp, signature}}
//
// The proof is a client-signed `POST /v1/auth/whoami {}` (see package
// identity). The node checks it and says who the person is; the gateway then
// issues its own short-lived session.
func (s *Server) session(w http.ResponseWriter, r *http.Request) {
	if !s.limiter.allow(remoteIP(r)) {
		failCode(w, http.StatusTooManyRequests, "rate_limited", "too many sign-in attempts, wait a minute")
		return
	}
	var in struct {
		Proof identity.Proof `json:"proof"`
	}
	if !decode(w, r, &in) {
		return
	}
	account, err := s.Verifier.Verify(r.Context(), in.Proof)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	if len(s.Allowed) > 0 && !s.Allowed[account] {
		fail(w, errForbidden, s.Log)
		return
	}
	token, expires, err := s.Sessions.Issue(account)
	if err != nil {
		fail(w, err, s.Log)
		return
	}
	// Warm the person's chats while the client moves on to its first call.
	s.Hub.Go(func() { _, _ = s.Hub.User(s.Hub.Context(), account) })
	write(w, http.StatusOK, map[string]any{"token": token, "expires_at": expires.UTC().Format(time.RFC3339)})
}
