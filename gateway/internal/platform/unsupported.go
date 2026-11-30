package platform

import "errors"

// Two upstream bridges cannot be run by the gateway. They stay in the list,
// with the reason, so a person is told rather than left wondering.
func init() {
	register(unsupported{base{Spec{
		ID: "imessage", Name: "iMessage", Protocol: "megabridge",
		Build:   Build{Repo: "mautrix/imessage"}, // not run, so no port
		Support: Unsupported,
		// Upstream's docs: it reads the Messages database of a Mac (or needs
		// SIP disabled / a jailbroken iOS device / an Android SMS app), so it
		// cannot run in a Linux container. Google Messages is its recommended
		// replacement for SMS.
		Reason: "Needs a Mac (or an Apple device) to run on, so it cannot run in this container. Use Google Messages for SMS.",
	}}})
	register(unsupported{base{Spec{
		ID: "googlechat", Name: "Google Chat", Protocol: "legacy-python",
		Build:   Build{Repo: "mautrix/googlechat", Ref: "v0.5.2"}, // not run, so no port
		Support: Unsupported,
		Reason:  "A legacy Python bridge with its own provisioning API, which the gateway does not speak yet.",
	}}})
}

type unsupported struct{ base }

func (unsupported) NormalizeIdentifier(string) (string, error) {
	return "", errors.New("this network is not available")
}
