package platform

import (
	"errors"
	"regexp"
	"strings"
)

// Facebook Messenger and Instagram are built from the same upstream
// repository (mautrix/meta), as two separate bridges since v26.07.
func init() {
	register(meta{base{Spec{
		ID: "facebook", Name: "Facebook Messenger", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/meta", Ref: "v0.2611.0", Cmd: "cmd/mautrix-meta", Port: 29319},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true, Avatar: true, Invite: true, Kick: true, Leave: true},
		Webview:   true,
		StartChat: StartChat{Supported: true, Kind: "id", Hint: "Facebook user id", Example: "100000000000000"},
	}}})
	register(meta{base{Spec{
		ID: "instagram", Name: "Instagram", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/meta", Ref: "v0.2611.0", Cmd: "cmd/mautrix-instagram", Port: 29330},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true, Avatar: true, Invite: true, Kick: true, Leave: true},
		Webview:   true,
		StartChat: StartChat{Supported: true, Kind: "id", Hint: "Instagram user id", Example: "17841400000000000"},
	}}})
}

type meta struct{ base }

var digits = regexp.MustCompile(`^[0-9]+$`)

// The bridge parses a numeric id.
func (meta) NormalizeIdentifier(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return "", ErrEmptyIdentifier
	}
	if !digits.MatchString(raw) {
		return "", errors.New("pick the person from your contacts: this network needs their numeric id")
	}
	return raw, nil
}
