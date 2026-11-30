package platform

import (
	"errors"
	"regexp"
	"strings"
)

func init() {
	register(irc{base{Spec{
		ID: "irc", Name: "IRC", Protocol: "megabridge",
		// Upstream has made no release: the build is pinned to a commit.
		Build:     Build{Repo: "mautrix/irc", Ref: "ab4f6676e429b79930a16529be3f6ee741faf4ca", Cmd: "cmd/mautrix-irc", Port: 29343},
		Support:   Experimental,
		Groups:    GroupSupport{Topic: true, Leave: true},
		Reason:    "Upstream has no release yet; built from a pinned commit.",
		StartChat: StartChat{Supported: true, Kind: "nick", Hint: "Nickname", Example: "alice"},
	}}})
}

type irc struct{ base }

// A nickname has no "/": the network is the one the chosen account is on.
var ircNick = regexp.MustCompile(`^[A-Za-z0-9_\[\]\\` + "`" + `^{|}\-.]+$`)

// NormalizeIdentifier takes a nickname. "network/nick" is accepted as well and
// reduced to the nick: the bridge picks the network from the account, and a nick
// with a slash in it is not a nick (an IRC server refuses to message it).
func (irc) NormalizeIdentifier(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	if i := strings.LastIndex(raw, "/"); i >= 0 {
		raw = strings.TrimSpace(raw[i+1:])
	}
	if raw == "" {
		return "", ErrEmptyIdentifier
	}
	if !ircNick.MatchString(raw) {
		return "", errors.New("use a nickname")
	}
	return raw, nil
}
