// Package platform holds the per-messenger side of the gateway: one adapter
// per network, each carrying what is specific to it, so the API above can
// present them all the same way.
//
// What lives here is only what a bridge cannot tell the gateway at runtime
// (what a chat can do comes from the room's own features, and the login flows
// come from the bridge itself): whether the container can run it at all,
// what a person types to start a chat, and which flows are not for people.
package platform

import (
	"errors"
	"regexp"
	"strings"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
)

// Support says whether the container can run a platform.
type Support string

const (
	// Supported: runs in the container as released upstream.
	Supported Support = "supported"
	// Experimental: runs, with a limitation the Reason spells out.
	Experimental Support = "experimental"
	// Unsupported: cannot be run by the gateway; the Reason says why.
	Unsupported Support = "unsupported"
)

// Build says where a bridge comes from, so the image can be built from the
// same pin the docs name. Ref is a release tag, or a commit when upstream has
// no release.
type Build struct {
	Repo string `json:"repo"`
	Ref  string `json:"ref"`
	Cmd  string `json:"cmd,omitempty"`
	Port int    `json:"port"`
}

// StartChat says how a person starts a new chat on the network.
type StartChat struct {
	// Supported is false when the bridge cannot create a chat from an
	// identifier (chats then only appear when the other side writes).
	Supported bool   `json:"supported"`
	Kind      string `json:"kind,omitempty"` // phone, username, handle, id, nick, contact
	Hint      string `json:"hint,omitempty"`
	Example   string `json:"example,omitempty"`
}

// GroupSupport says which changes to a group the network's bridge takes from the Matrix side.
//
// A bridge only acts on a Matrix membership or room-metadata event when its connector implements
// the handler for it; the bridge's capabilities do not list that, so this table is read from each
// connector's source (HandleMatrixMembership, HandleMatrixRoomName/Topic/Avatar,
// HandleMatrixPowerLevels) at the pinned release. Creating a group is not here: the bridge states
// that itself at runtime (GET /v3/capabilities).
type GroupSupport struct {
	Rename bool `json:"rename,omitempty"`
	Topic  bool `json:"topic,omitempty"`
	Avatar bool `json:"avatar,omitempty"`
	Invite bool `json:"invite,omitempty"`
	Kick   bool `json:"kick,omitempty"`
	Leave  bool `json:"leave,omitempty"`
	// Roles: making a member an admin (a Matrix power level the bridge turns into the network's role).
	Roles bool `json:"roles,omitempty"`
}

// Any reports whether any change is supported.
func (g GroupSupport) Any() bool { return g != GroupSupport{} }

// Spec is the static description of a platform.
type Spec struct {
	ID       string  `json:"id"` // the bridge's network id: what m.bridge's protocol.id says
	Name     string  `json:"name"`
	Protocol string  `json:"protocol"` // megabridge or discord-legacy
	Build    Build   `json:"build"`
	Support  Support `json:"support"`
	Reason   string  `json:"reason,omitempty"`
	// Requires names the settings an administrator must provide before the
	// bridge can start (Telegram needs its own API id and hash).
	Requires  []string  `json:"requires,omitempty"`
	StartChat StartChat `json:"start_chat"`
	// Webview: logging in needs a web view (cookie extraction).
	Webview bool `json:"webview,omitempty"`
	// Groups is what a person can change about a group of this network.
	Groups GroupSupport `json:"groups"`
}

// Adapter is one messenger.
type Adapter interface {
	Spec() Spec
	// NormalizeIdentifier turns what a person typed into what the bridge
	// resolves, or says why it cannot.
	NormalizeIdentifier(raw string) (string, error)
	// FilterFlows removes login flows that are not for people.
	FilterFlows(flows []bridge.Flow) []bridge.Flow
}

// base implements the defaults; each platform embeds it and overrides what differs.
type base struct{ spec Spec }

func (b base) Spec() Spec                                { return b.spec }
func (b base) FilterFlows(f []bridge.Flow) []bridge.Flow { return f }
func (b base) NormalizeIdentifier(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return "", ErrEmptyIdentifier
	}
	return raw, nil
}

// Errors an adapter reports about an identifier.
var (
	ErrEmptyIdentifier = errors.New("who do you want to message?")
	ErrNoChatStart     = errors.New("this network cannot start a chat from a name; chats appear when the other person writes first")
)

var nonPhone = regexp.MustCompile(`[\s().\-/]`)
var phoneDigits = regexp.MustCompile(`^\+[0-9]{6,15}$`)

// intlPhone reads an international phone number ("+1 (555) 123-4567").
func intlPhone(raw string) (string, error) {
	p := nonPhone.ReplaceAllString(strings.TrimSpace(raw), "")
	if p == "" {
		return "", ErrEmptyIdentifier
	}
	if !phoneDigits.MatchString(p) {
		return "", errors.New("use an international phone number with the country code, like +15551234567")
	}
	return p, nil
}

// withoutAt drops the leading @ people put before a handle.
func withoutAt(raw string) string { return strings.TrimPrefix(strings.TrimSpace(raw), "@") }
