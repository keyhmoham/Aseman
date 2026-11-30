// Package identity proves who is calling the gateway.
//
// A person's Decillion identity is an Ed25519 key that only their client
// holds. The client signs one ordinary `POST /v1/auth/whoami` and hands the
// headers it produced to the gateway as a proof. The gateway replays that
// request to the Decillion node once: the node checks the signature, the
// bearer token and the nonce (a proof cannot be used twice) and answers who
// it is. The gateway then issues its own short-lived session, so the rest of
// the traffic does not cost a node round trip each. No node change is needed
// and no key ever leaves the client.
package identity

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"regexp"
	"strings"
	"time"
)

// Header names of the Decillion request-signing protocol.
const (
	headerNonce     = "X-Decillion-Nonce"
	headerTimestamp = "X-Decillion-Timestamp"
	headerSignature = "X-Decillion-Signature"
)

// Proof is the header set of a client-signed `POST /v1/auth/whoami {}`.
type Proof struct {
	Authorization string `json:"authorization"`
	Nonce         string `json:"nonce"`
	Timestamp     string `json:"timestamp"`
	Signature     string `json:"signature"`
}

// Errors the API maps to statuses.
var (
	ErrInvalidProof    = errors.New("the identity proof was refused")
	ErrNodeUnreachable = errors.New("the Decillion node could not be reached")
	ErrNotAPerson      = errors.New("only a person's account can use messengers")
	ErrBadSession      = errors.New("the session is not valid")
	ErrExpired         = errors.New("the session has expired")
)

var accountID = regexp.MustCompile(`^[0-9a-f]{32}$`)

// ValidAccountID reports whether id is a Decillion account id. Only such ids
// become part of a Matrix user id, so nothing a caller sends can inject one.
func ValidAccountID(id string) bool { return accountID.MatchString(id) }

// Verifier asks the Decillion node who a proof belongs to.
type Verifier struct {
	NodeURL string
	HTTP    *http.Client
}

// Verify replays proof against the node and returns the account id.
func (v *Verifier) Verify(ctx context.Context, p Proof) (string, error) {
	if p.Authorization == "" || p.Nonce == "" || p.Timestamp == "" || p.Signature == "" {
		return "", fmt.Errorf("%w: the proof is incomplete", ErrInvalidProof)
	}
	cl := v.HTTP
	if cl == nil {
		cl = &http.Client{Timeout: 15 * time.Second}
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, v.NodeURL+"/v1/auth/whoami", bytes.NewReader([]byte("{}")))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Accept", "application/json")
	req.Header.Set("Authorization", p.Authorization)
	req.Header.Set(headerNonce, p.Nonce)
	req.Header.Set(headerTimestamp, p.Timestamp)
	req.Header.Set(headerSignature, p.Signature)
	resp, err := cl.Do(req)
	if err != nil {
		return "", fmt.Errorf("%w: %v", ErrNodeUnreachable, err)
	}
	defer resp.Body.Close()
	body, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<16))
	switch {
	case resp.StatusCode == http.StatusUnauthorized || resp.StatusCode == http.StatusForbidden:
		return "", ErrInvalidProof
	case resp.StatusCode >= 500:
		return "", fmt.Errorf("%w: status %d", ErrNodeUnreachable, resp.StatusCode)
	case resp.StatusCode != http.StatusOK:
		return "", fmt.Errorf("%w: status %d", ErrInvalidProof, resp.StatusCode)
	}
	var who struct {
		ID   string `json:"id"`
		Kind string `json:"kind"`
	}
	if err := json.Unmarshal(body, &who); err != nil {
		return "", fmt.Errorf("%w: unreadable answer", ErrInvalidProof)
	}
	who.ID = strings.ToLower(who.ID)
	if !ValidAccountID(who.ID) {
		return "", fmt.Errorf("%w: unexpected account id", ErrInvalidProof)
	}
	if who.Kind != "user" {
		return "", ErrNotAPerson
	}
	return who.ID, nil
}

// Sessions issues and checks gateway sessions: an account id and an expiry,
// signed with the gateway's secret.
type Sessions struct {
	Secret []byte
	TTL    time.Duration
	Now    func() time.Time
}

func (s *Sessions) now() time.Time {
	if s.Now != nil {
		return s.Now()
	}
	return time.Now()
}

type claims struct {
	Sub string `json:"sub"`
	Iat int64  `json:"iat"`
	Exp int64  `json:"exp"`
}

func (s *Sessions) mac(payload string) []byte {
	m := hmac.New(sha256.New, s.Secret)
	m.Write([]byte("aseman-session-v1."))
	m.Write([]byte(payload))
	return m.Sum(nil)
}

// Issue makes a session for account that ends after the TTL.
func (s *Sessions) Issue(account string) (token string, expires time.Time, err error) {
	if !ValidAccountID(account) {
		return "", time.Time{}, errors.New("not an account id")
	}
	if len(s.Secret) < 32 {
		return "", time.Time{}, errors.New("the session secret is too short")
	}
	now := s.now()
	expires = now.Add(s.TTL)
	raw, _ := json.Marshal(claims{Sub: account, Iat: now.Unix(), Exp: expires.Unix()})
	payload := base64.RawURLEncoding.EncodeToString(raw)
	return payload + "." + base64.RawURLEncoding.EncodeToString(s.mac(payload)), expires, nil
}

// Check returns the account a session belongs to.
func (s *Sessions) Check(token string) (string, error) {
	payload, sig, ok := strings.Cut(token, ".")
	if !ok || payload == "" || sig == "" {
		return "", ErrBadSession
	}
	given, err := base64.RawURLEncoding.DecodeString(sig)
	if err != nil || subtle.ConstantTimeCompare(given, s.mac(payload)) != 1 {
		return "", ErrBadSession
	}
	raw, err := base64.RawURLEncoding.DecodeString(payload)
	if err != nil {
		return "", ErrBadSession
	}
	var c claims
	if json.Unmarshal(raw, &c) != nil || !ValidAccountID(c.Sub) {
		return "", ErrBadSession
	}
	if s.now().Unix() >= c.Exp {
		return "", ErrExpired
	}
	return c.Sub, nil
}

// MXID is the Matrix user id of an account on server.
func MXID(account, server string) string { return "@aseman_" + account + ":" + server }

// AccountOf reads the account out of an MXID this gateway made, and says
// whether it is one.
func AccountOf(mxid, server string) (string, bool) {
	suffix := ":" + server
	if !strings.HasPrefix(mxid, "@aseman_") || !strings.HasSuffix(mxid, suffix) {
		return "", false
	}
	id := strings.TrimSuffix(strings.TrimPrefix(mxid, "@aseman_"), suffix)
	return id, ValidAccountID(id)
}
