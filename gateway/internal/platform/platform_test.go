package platform

import (
	"strings"
	"testing"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
)

// networkIDs are the protocol ids each bridge reports, read from each
// bridge's connector source (NetworkID) and, for telegram, from a live bridge.
var networkIDs = map[string]int{
	"whatsapp": 29318, "telegram": 29317, "signal": 29328, "facebook": 29319, "instagram": 29330,
	"gmessages": 29336, "discord": 29334, "slack": 29335, "gvoice": 29338, "twitter": 29327,
	"bluesky": 29340, "linkedin": 29341, "zulip": 29342, "irc": 29343,
}

func TestEveryUpstreamBridgeIsPresentWithItsVerifiedPort(t *testing.T) {
	for id, port := range networkIDs {
		a, ok := Get(id)
		if !ok {
			t.Errorf("%s is missing", id)
			continue
		}
		if a.Spec().Build.Port != port {
			t.Errorf("%s: port %d, upstream default is %d", id, a.Spec().Build.Port, port)
		}
	}
	for _, id := range []string{"imessage", "googlechat"} {
		a, ok := Get(id)
		if !ok || a.Spec().Support != Unsupported || a.Spec().Reason == "" {
			t.Errorf("%s must be listed as unsupported with a reason", id)
		}
	}
	if got, want := len(All()), len(networkIDs)+2; got != want {
		t.Errorf("%d platforms, want %d", got, want)
	}
}

func TestSpecsAreConsistent(t *testing.T) {
	ports := map[int]string{}
	for _, a := range All() {
		s := a.Spec()
		if s.ID == "" || s.Name == "" || s.Build.Repo == "" {
			t.Errorf("incomplete: %+v", s)
		}
		switch s.Support {
		case Supported:
		case Experimental, Unsupported:
			if s.Reason == "" {
				t.Errorf("%s: a limitation must say what it is", s.ID)
			}
		default:
			t.Errorf("%s: unknown support %q", s.ID, s.Support)
		}
		if s.Support != Unsupported {
			if s.Build.Ref == "" || s.Build.Port == 0 {
				t.Errorf("%s: a runnable bridge needs a pinned ref and a port", s.ID)
			}
			if other, dup := ports[s.Build.Port]; dup {
				t.Errorf("%s and %s share port %d", s.ID, other, s.Build.Port)
			}
			ports[s.Build.Port] = s.ID
			if s.Protocol == "megabridge" && s.Build.Cmd == "" {
				t.Errorf("%s: a megabridge needs its cmd", s.ID)
			}
		}
		if s.StartChat.Supported && (s.StartChat.Kind == "" || s.StartChat.Hint == "") {
			t.Errorf("%s: a chat start must say what to type", s.ID)
		}
		// A pinned ref is a release tag, or a full commit when there is no release.
		if s.Build.Ref != "" && !strings.HasPrefix(s.Build.Ref, "v") && len(s.Build.Ref) != 40 {
			t.Errorf("%s: ref %q is neither a tag nor a commit", s.ID, s.Build.Ref)
		}
	}
}

func TestIdentifierNormalisation(t *testing.T) {
	cases := []struct {
		platform, in, want string
		wantErr            bool
	}{
		{"whatsapp", " +1 (555) 123-4567 ", "+15551234567", false},
		{"whatsapp", "5551234567", "", true}, // no country code
		{"telegram", "@durov", "durov", false},
		{"telegram", "+44 20 7946 0958", "+442079460958", false},
		{"telegram", "123456", "123456", false},
		{"telegram", "ab", "", true},
		{"telegram", "bad__name", "", true},
		{"signal", "+15551234567", "+15551234567", false},
		{"signal", "alice.01", "alice.01", false},
		{"signal", "@alice.01", "@alice.01", false},
		{"signal", "alice", "", true},
		{"gmessages", "(555) 123-4567", "5551234567", false},
		{"gvoice", "+15551234567", "+15551234567", false},
		{"twitter", "@jack", "jack", false},
		{"slack", "u012abc", "U012ABC", false},
		{"slack", "alice", "", true},
		{"facebook", "100000", "100000", false},
		{"facebook", "alice", "", true},
		{"instagram", "1784", "1784", false},
		{"irc", "libera/alice", "alice", false}, // the network comes from the account, and a nick has no slash
		{"irc", "alice", "alice", false},
		{"irc", "libera/", "", true},
		{"irc", "bad nick", "", true},
		{"linkedin", "anyone", "", true},
		{"discord", "x", "", true},
		{"bluesky", "x", "", true},
		{"zulip", "x", "", true},
		{"imessage", "x", "", true},
	}
	for _, c := range cases {
		a, _ := Get(c.platform)
		got, err := a.NormalizeIdentifier(c.in)
		if (err != nil) != c.wantErr || got != c.want {
			t.Errorf("%s %q -> %q, %v (want %q err=%v)", c.platform, c.in, got, err, c.want, c.wantErr)
		}
	}
	for _, p := range []string{"whatsapp", "telegram", "irc", "twitter"} {
		a, _ := Get(p)
		if _, err := a.NormalizeIdentifier("   "); err != ErrEmptyIdentifier {
			t.Errorf("%s: blank must be ErrEmptyIdentifier, got %v", p, err)
		}
	}
}

func TestNoChatStartPlatformsAgreeWithTheirSpec(t *testing.T) {
	for _, id := range []string{"discord", "bluesky", "zulip"} {
		a, _ := Get(id)
		if a.Spec().StartChat.Supported {
			t.Errorf("%s has no identifier resolver upstream", id)
		}
		if _, err := a.NormalizeIdentifier("x"); err != ErrNoChatStart && id != "discord" {
			t.Errorf("%s: %v", id, err)
		}
	}
}

func TestTelegramHidesItsDoNotUseFlow(t *testing.T) {
	a, _ := Get("telegram")
	got := a.FilterFlows([]bridge.Flow{{ID: "phone"}, {ID: "qr"}, {ID: "bot"}, {ID: "manual"}})
	if len(got) != 3 {
		t.Fatalf("%+v", got)
	}
	for _, f := range got {
		if f.ID == "manual" {
			t.Fatal("manual must be hidden")
		}
	}
	w, _ := Get("whatsapp")
	if len(w.FilterFlows([]bridge.Flow{{ID: "qr"}, {ID: "manual"}})) != 2 {
		t.Fatal("other platforms keep every flow the bridge offers")
	}
}

func TestConnectValidatesTheContainersBridgeList(t *testing.T) {
	good := bridge.Entry{Platform: "telegram", URL: "http://127.0.0.1:29317", Secret: strings.Repeat("s", 20)}
	if l, err := Connect([]bridge.Entry{good}); err != nil || len(l.Enabled()) != 1 {
		t.Fatalf("%v", err)
	}
	if l, _ := Connect(nil); len(l.Enabled()) != 0 {
		t.Fatal("no bridges is a valid, empty setup")
	}
	bad := map[string]bridge.Entry{
		"unknown platform":     {Platform: "myspace", URL: "http://x", Secret: strings.Repeat("s", 20)},
		"unsupported platform": {Platform: "imessage", URL: "http://x", Secret: strings.Repeat("s", 20)},
		"short secret":         {Platform: "telegram", URL: "http://x", Secret: "short"},
		"no url":               {Platform: "telegram", Secret: strings.Repeat("s", 20)},
		"wrong protocol":       {Platform: "telegram", URL: "http://x", Secret: strings.Repeat("s", 20), Protocol: "discord-legacy"},
	}
	for name, e := range bad {
		if _, err := Connect([]bridge.Entry{e}); err == nil {
			t.Errorf("%s: must be refused", name)
		}
	}
	if _, err := Connect([]bridge.Entry{good, good}); err == nil {
		t.Error("a platform listed twice must be refused")
	}
}

func TestLoadEntries(t *testing.T) {
	if e, err := LoadEntries(t.TempDir() + "/none.json"); err != nil || e != nil {
		t.Fatalf("a missing file means no bridges: %v %v", e, err)
	}
}
