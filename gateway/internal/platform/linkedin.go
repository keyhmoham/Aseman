package platform

import "errors"

func init() {
	register(linkedin{base{Spec{
		ID: "linkedin", Name: "LinkedIn", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/linkedin", Ref: "v0.2611.0", Cmd: "cmd/mautrix-linkedin", Port: 29341},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true, Invite: true, Kick: true, Leave: true},
		Webview:   true,
		StartChat: StartChat{Supported: true, Kind: "contact", Hint: "Pick from your connections"},
	}}})
}

type linkedin struct{ base }

// The bridge only resolves LinkedIn's own user ids, which a person never types.
func (linkedin) NormalizeIdentifier(string) (string, error) {
	return "", errors.New("pick the person from your connections")
}
