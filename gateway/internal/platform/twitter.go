package platform

func init() {
	register(twitter{base{Spec{
		ID: "twitter", Name: "X (Twitter)", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/twitter", Ref: "v0.2609.0", Cmd: "cmd/mautrix-twitter", Port: 29327},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true, Avatar: true, Invite: true},
		Webview:   true,
		StartChat: StartChat{Supported: true, Kind: "handle", Hint: "@handle", Example: "@jack"},
	}}})
}

type twitter struct{ base }

// The bridge looks the handle up by its screen name, without the @.
func (twitter) NormalizeIdentifier(raw string) (string, error) {
	h := withoutAt(raw)
	if h == "" {
		return "", ErrEmptyIdentifier
	}
	return h, nil
}
