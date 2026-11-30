package platform

func init() {
	register(zulip{base{Spec{
		ID: "zulip", Name: "Zulip", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/zulip", Ref: "v0.2511.0", Cmd: "cmd/mautrix-zulip", Port: 29342},
		Support:   Experimental,
		Reason:    "Upstream's newest release is from November 2025, and it cannot start a chat from an address.",
		StartChat: StartChat{Supported: false},
	}}})
}

type zulip struct{ base }

func (zulip) NormalizeIdentifier(string) (string, error) { return "", ErrNoChatStart }
