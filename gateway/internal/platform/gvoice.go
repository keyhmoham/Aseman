package platform

func init() {
	register(gvoice{base{Spec{
		ID: "gvoice", Name: "Google Voice", Protocol: "megabridge",
		Build:   Build{Repo: "mautrix/gvoice", Ref: "v0.2611.0", Cmd: "cmd/mautrix-gvoice", Port: 29338},
		Support: Experimental,
		// Upstream's docker setup page: sending with non-Workspace accounts
		// needs Electron, which the Docker image does not contain.
		Reason:    "Sending from a personal (non-Workspace) Google account needs Electron, which a container cannot run. Receiving and Workspace accounts work.",
		StartChat: StartChat{Supported: true, Kind: "phone", Hint: "Phone number with country code", Example: "+15551234567"},
	}}})
}

type gvoice struct{ base }

func (gvoice) NormalizeIdentifier(raw string) (string, error) { return intlPhone(raw) }
