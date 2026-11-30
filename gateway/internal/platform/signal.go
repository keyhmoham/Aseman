package platform

import (
	"errors"
	"regexp"
	"strings"
)

func init() {
	register(signal{base{Spec{
		ID: "signal", Name: "Signal", Protocol: "megabridge",
		// Built with Rust (libsignal) as well as Go: the slowest image step.
		Build:     Build{Repo: "mautrix/signal", Ref: "v0.2611.0", Cmd: "cmd/mautrix-signal", Port: 29328},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true, Topic: true, Avatar: true, Invite: true, Kick: true, Leave: true, Roles: true},
		StartChat: StartChat{Supported: true, Kind: "phone", Hint: "Phone number with country code, or username", Example: "+15551234567"},
	}}})
}

type signal struct{ base }

var signalUser = regexp.MustCompile(`^@?[A-Za-z_][A-Za-z0-9_]{2,31}\.[0-9]{2,}$`)

// The bridge takes an international phone number, a username (name.01), a
// signal.me link, or a user id.
func (signal) NormalizeIdentifier(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	switch {
	case raw == "":
		return "", ErrEmptyIdentifier
	case strings.HasPrefix(raw, "+"):
		return intlPhone(raw)
	case strings.HasPrefix(raw, "https://signal.me/"):
		return raw, nil
	case signalUser.MatchString(raw):
		return raw, nil
	}
	return "", errors.New("use a phone number with +country code, a username like name.01, or a signal.me link")
}
