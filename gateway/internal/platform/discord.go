package platform

func init() {
	register(discord{base{Spec{
		ID: "discord", Name: "Discord", Protocol: "discord-legacy",
		// mautrix-discord has not moved to the megabridge framework: it is
		// still released as v0.7.x and has its own provisioning API.
		Build:     Build{Repo: "mautrix/discord", Ref: "v0.7.7", Port: 29334},
		Support:   Supported,
		Reason:    "Token login only. Chats appear as your servers are bridged.",
		StartChat: StartChat{Supported: false},
	}}})
}

type discord struct{ base }

func (discord) NormalizeIdentifier(string) (string, error) { return "", ErrNoChatStart }
