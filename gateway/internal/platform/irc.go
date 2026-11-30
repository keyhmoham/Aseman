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
		Reason:    "Upstream has no release yet; built from a pinned commit.",
		StartChat: StartChat{Supported: true, Kind: "nick", Hint: "Nickname, or network/nickname", Example: "libera/alice"},
	}}})
}

type irc struct{ base }

var ircNick = regexp.MustCompile(`^[A-Za-z0-9_\[\]\\` + "`" + `^{|}\-/.]+$`)

func (irc) NormalizeIdentifier(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return "", ErrEmptyIdentifier
	}
	if !ircNick.MatchString(raw) {
		return "", errors.New("use a nickname, or network/nickname")
	}
	return raw, nil
}
