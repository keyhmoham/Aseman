package platform

import (
	"errors"
	"regexp"
	"strings"
)

func init() {
	register(gmessages{base{Spec{
		ID: "gmessages", Name: "Google Messages (SMS/RCS)", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/gmessages", Ref: "v0.2611.0", Cmd: "cmd/mautrix-gmessages", Port: 29336},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true},
		StartChat: StartChat{Supported: true, Kind: "phone", Hint: "Phone number", Example: "+15551234567"},
	}}})
}

type gmessages struct{ base }

var nationalPhone = regexp.MustCompile(`^\+?[0-9]{3,15}$`)

// The bridge accepts national numbers too (it uses the phone's own region).
func (gmessages) NormalizeIdentifier(raw string) (string, error) {
	p := nonPhone.ReplaceAllString(strings.TrimSpace(raw), "")
	if p == "" {
		return "", ErrEmptyIdentifier
	}
	if !nationalPhone.MatchString(p) {
		return "", errors.New("use a phone number")
	}
	return p, nil
}
