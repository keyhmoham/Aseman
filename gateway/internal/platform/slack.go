package platform

import (
	"errors"
	"regexp"
	"strings"
)

func init() {
	register(slack{base{Spec{
		ID: "slack", Name: "Slack", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/slack", Ref: "v0.2611.0", Cmd: "cmd/mautrix-slack", Port: 29335},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true, Topic: true, Invite: true, Kick: true, Leave: true},
		Webview:   true,
		StartChat: StartChat{Supported: true, Kind: "id", Hint: "Slack member id (starts with U)", Example: "U012ABCDEF"},
	}}})
}

type slack struct{ base }

var slackID = regexp.MustCompile(`^[UW][A-Z0-9]{2,}$`)

// The bridge wants a Slack member id (uppercase).
func (slack) NormalizeIdentifier(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return "", ErrEmptyIdentifier
	}
	if id := strings.ToUpper(raw); slackID.MatchString(id) {
		return id, nil
	}
	return "", errors.New("pick the person from your contacts: Slack needs their member id (starts with U)")
}
