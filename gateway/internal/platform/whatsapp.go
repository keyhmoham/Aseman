package platform

func init() {
	register(whatsapp{base{Spec{
		ID: "whatsapp", Name: "WhatsApp", Protocol: "megabridge",
		Build:     Build{Repo: "mautrix/whatsapp", Ref: "v0.2611.0", Cmd: "cmd/mautrix-whatsapp", Port: 29318},
		Support:   Supported,
		Groups:    GroupSupport{Rename: true, Topic: true, Avatar: true, Invite: true, Kick: true, Leave: true},
		StartChat: StartChat{Supported: true, Kind: "phone", Hint: "Phone number with country code", Example: "+15551234567"},
	}}})
}

type whatsapp struct{ base }

func (whatsapp) NormalizeIdentifier(raw string) (string, error) { return intlPhone(raw) }
