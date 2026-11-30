package platform

import (
	"errors"
	"regexp"
	"strings"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
)

func init() {
	register(telegram{base{Spec{
		ID: "telegram", Name: "Telegram", Protocol: "megabridge",
		Build:   Build{Repo: "mautrix/telegram", Ref: "v0.2611.0", Cmd: "cmd/mautrix-telegram", Port: 29317},
		Support: Supported,
		Groups:  GroupSupport{Rename: true, Avatar: true, Invite: true, Kick: true, Leave: true},
		// Telegram's bridge needs the node's own app credentials from
		// https://my.telegram.org/apps; without them it cannot start.
		Requires:  []string{"ASEMAN_TELEGRAM_API_ID", "ASEMAN_TELEGRAM_API_HASH"},
		StartChat: StartChat{Supported: true, Kind: "username", Hint: "@username, phone number or user id", Example: "@durov"},
	}}})
}

type telegram struct{ base }

var tgUsername = regexp.MustCompile(`^[A-Za-z][A-Za-z0-9_]{3,31}$`)

// The bridge resolves "+phone", a numeric user id, or a username.
func (telegram) NormalizeIdentifier(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	switch {
	case raw == "":
		return "", ErrEmptyIdentifier
	case strings.HasPrefix(raw, "+"):
		return intlPhone(raw)
	case regexp.MustCompile(`^[0-9]+$`).MatchString(raw):
		return raw, nil
	}
	if u := withoutAt(raw); tgUsername.MatchString(u) && !strings.Contains(u, "__") {
		return u, nil
	}
	return "", errors.New("use @username, a phone number with +country code, or a numeric user id")
}

// The bridge itself calls its "manual" login (existing session credentials)
// "advanced, do not use": it is not offered to people.
func (telegram) FilterFlows(flows []bridge.Flow) []bridge.Flow {
	out := make([]bridge.Flow, 0, len(flows))
	for _, f := range flows {
		if f.ID != "manual" {
			out = append(out, f)
		}
	}
	return out
}
