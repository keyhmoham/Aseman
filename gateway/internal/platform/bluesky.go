package platform

func init() {
	register(bluesky{base{Spec{
		ID: "bluesky", Name: "Bluesky", Protocol: "megabridge",
		// Upstream's newest release is v0.2510.0 (October 2025); it has no
		// identifier resolver, so chats appear only when the other side writes.
		Build:     Build{Repo: "mautrix/bluesky", Ref: "v0.2510.0", Cmd: "cmd/mautrix-bluesky", Port: 29340},
		Support:   Experimental,
		Reason:    "Upstream has not released since October 2025, and cannot start a chat from a handle.",
		StartChat: StartChat{Supported: false},
	}}})
}

type bluesky struct{ base }

func (bluesky) NormalizeIdentifier(string) (string, error) { return "", ErrNoChatStart }
