package plugins_test

import (
	"crypto/sha256"
	"encoding/hex"
	"os/exec"
	"strings"
	"testing"
	"testing/fstest"

	gatewayplugins "github.com/keyhmoham/aseman/gateway/plugins"

	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/plugins"
)

func TestTheFirstPartyPluginsLoadAndAreValid(t *testing.T) {
	r, err := plugins.Load(gatewayplugins.FS)
	if err != nil {
		t.Fatal(err)
	}
	list := r.List()
	got := []string{}
	for _, s := range list {
		got = append(got, s.ID)
		if s.Hash == "" || s.Size == 0 || s.Version == "" {
			t.Errorf("%+v", s)
		}
	}
	if strings.Join(got, ",") != "bluesky,discord,generic,gmessages,gvoice,irc,linkedin,meta,signal,slack,telegram,twitter,whatsapp,zulip" {
		t.Fatalf("%v", got)
	}
	g, _ := r.Get("generic")
	if g.Manifest.Networks[0] != "*" {
		t.Fatalf("%+v", g.Manifest)
	}
}

func TestEveryPluginParsesAsJavaScript(t *testing.T) {
	node, err := exec.LookPath("node")
	if err != nil {
		t.Skip("node is not installed: the plugins' syntax is checked by the app's own tests too")
	}
	r, _ := plugins.Load(gatewayplugins.FS)
	for _, s := range r.List() {
		p, _ := r.Get(s.ID)
		cmd := exec.Command(node, "--check", "-")
		cmd.Stdin = strings.NewReader(string(p.Code))
		if out, err := cmd.CombinedOutput(); err != nil {
			t.Errorf("%s: %v\n%s", s.ID, err, out)
		}
	}
}

func TestAHashChangesWhenThePluginDoes(t *testing.T) {
	mk := func(code string) string {
		fs := fstest.MapFS{
			"pp/manifest.json": {Data: []byte(`{"id":"pp","name":"P","version":"1","networks":["x"],"runtime":"quickjs","entry":"main.js","hooks":["renderMessage"],"capabilities":["messenger.render"]}`)},
			"pp/main.js":       {Data: []byte(code)},
		}
		r, err := plugins.Load(fs)
		if err != nil {
			t.Fatal(err)
		}
		p, _ := r.Get("pp")
		return p.Hash
	}
	if mk("a") == mk("b") || mk("a") != mk("a") {
		t.Fatal("the hash must follow the code")
	}
	sum := sha256.Sum256([]byte("a"))
	if mk("a") != hex.EncodeToString(sum[:]) {
		t.Fatal("the hash is the SHA-256 of the code, so the app can check what it fetched")
	}
}

func TestAManifestCannotAskForWhatTheHostDoesNotKnow(t *testing.T) {
	for name, manifest := range map[string]string{
		"an unknown capability":           `{"id":"pp","name":"P","version":"1","networks":["x"],"runtime":"quickjs","entry":"main.js","capabilities":["fs.read"]}`,
		"an unknown hook":                 `{"id":"pp","name":"P","version":"1","networks":["x"],"runtime":"quickjs","entry":"main.js","hooks":["exec"]}`,
		"another runtime":                 `{"id":"pp","name":"P","version":"1","networks":["x"],"runtime":"native","entry":"main.js"}`,
		"another entry":                   `{"id":"pp","name":"P","version":"1","networks":["x"],"runtime":"quickjs","entry":"../x.js"}`,
		"no networks":                     `{"id":"pp","name":"P","version":"1","networks":[],"runtime":"quickjs","entry":"main.js"}`,
		"an id that is not its directory": `{"id":"qq","name":"P","version":"1","networks":["x"],"runtime":"quickjs","entry":"main.js"}`,
		"an id with a path":               `{"id":"../pp","name":"P","version":"1","networks":["x"],"runtime":"quickjs","entry":"main.js"}`,
	} {
		fs := fstest.MapFS{"pp/manifest.json": {Data: []byte(manifest)}, "pp/main.js": {Data: []byte("x")}}
		if _, err := plugins.Load(fs); err == nil {
			t.Errorf("%s was loaded", name)
		}
	}
}

// Every network the gateway can run has a plugin of its own, so a network added to the registry cannot
// be forgotten when plugins are written.
func TestEveryRunnableNetworkHasAPluginOfItsOwn(t *testing.T) {
	r, err := plugins.Load(gatewayplugins.FS)
	if err != nil {
		t.Fatal(err)
	}
	for _, a := range platform.All() {
		spec := a.Spec()
		if spec.Support == platform.Unsupported {
			continue
		}
		found := ""
		for _, s := range r.List() {
			for _, n := range s.Networks {
				if n == spec.ID {
					found = s.ID
				}
			}
		}
		if found == "" {
			t.Errorf("%s has no plugin that names it", spec.ID)
		}
	}
	// And no plugin names a network that does not exist.
	for _, s := range r.List() {
		for _, n := range s.Networks {
			if n == "*" {
				continue
			}
			if _, ok := platform.Get(n); !ok {
				t.Errorf("plugin %s names an unknown network %q", s.ID, n)
			}
		}
	}
}

// bridgeKeys is what each bridge adds to a message, read from its source at the release the container
// pins (see the header of each plugin). Every key must be handled by its plugin, or by the generic plugin
// for what every bridge shares. A key that is on this list and not in the code is a feature that was
// found and not drawn; a key a bridge starts sending is added here when the pin moves.
var bridgeKeys = map[string][]string{
	"whatsapp": {"fi.mau.whatsapp.business_message_type", "fi.mau.whatsapp.hydrated_template_id", "fi.mau.whatsapp.source_broadcast_list",
		"fi.mau.whatsapp.invite", "fi.mau.whatsapp.list_reply", "fi.mau.whatsapp.template_button_reply", "fi.mau.whatsapp.buttons_response_message",
		"fi.mau.whatsapp.interactive_response_message", "fi.mau.whatsapp.rich_message", "fi.mau.whatsapp.non_json_rich_message",
		"fi.mau.whatsapp.rich_response_id", "fi.mau.whatsapp.stickerpack", "fi.mau.whatsapp.failed_media"},
	"telegram": {"fi.mau.telegram.contact", "fi.mau.telegram.dice", "fi.mau.telegram.venue_id", "fi.mau.telegram.sponsored", "fi.mau.telegram.stickerpack",
		"fi.mau.telegram.unexpected_empty_message", "fi.mau.telegram.spoiler", "fi.mau.telegram.round_message", "fi.mau.telegram.live_photo",
		"fi.mau.telegram.gif", "fi.mau.telegram.animated_sticker", "fi.mau.telegram.force_document"},
	"signal":  {"fi.mau.signal.contact", "fi.mau.signal.payment", "fi.mau.signal.gift_badge", "fi.mau.signal.stickerpack", "fi.mau.signal.poll"},
	"discord": {"fi.mau.discord.webhook_metadata", "fi.mau.discord.gifv"},
	"meta": {"external_url", "com.beeper.meta.full_post_title", "com.beeper.meta.caption_body_text", "com.beeper.relation_preview_type",
		"com.beeper.relation_snippet", "fi.mau.instagram.xma_fetch_status", "com.beeper.unresolved_media", "fi.mau.meta.temporary_unsupported_type",
		"fi.mau.meta.unsupported_slide_content_too_long"},
	// What every bridge built on bridgev2 shares.
	"generic": {"com.beeper.action_message", "com.beeper.disappearing_timer", "com.beeper.view_limited", "com.beeper.per_message_profile",
		"com.beeper.linkpreviews", "com.beeper.unsupported_event", ".undecryptable", ".unsupported", "org.matrix.msc3488.location",
		"page.codeberg.everypizza.msc4193.spoiler"},
}

func TestEveryKeyABridgeAddsIsHandledByItsPlugin(t *testing.T) {
	r, err := plugins.Load(gatewayplugins.FS)
	if err != nil {
		t.Fatal(err)
	}
	for id, keys := range bridgeKeys {
		p, ok := r.Get(id)
		if !ok {
			t.Errorf("no plugin %s", id)
			continue
		}
		for _, k := range keys {
			if !strings.Contains(string(p.Code), k) {
				t.Errorf("plugin %s does not handle %q", id, k)
			}
		}
	}
}

// A plugin asks only for what it uses: the ones that open a link or copy text say so, the rest cannot.
func TestPluginsAskOnlyForTheCapabilitiesTheyUse(t *testing.T) {
	r, _ := plugins.Load(gatewayplugins.FS)
	uses := map[string]string{"messenger.open_url": "type: 'open_url'", "messenger.copy": "type: 'copy'", "messenger.vote": "type: 'vote'", "messenger.react": "type: 'react'", "messenger.composer": "type: 'dialog'"}
	for _, s := range r.List() {
		p, _ := r.Get(s.ID)
		for _, c := range s.Capabilities {
			if c == "messenger.render" {
				continue
			}
			if !strings.Contains(string(p.Code), uses[c]) {
				t.Errorf("plugin %s asks for %s and never uses it", s.ID, c)
			}
		}
		for c, needle := range uses {
			if strings.Contains(string(p.Code), needle) {
				have := false
				for _, x := range s.Capabilities {
					have = have || x == c
				}
				if !have {
					t.Errorf("plugin %s does %q without asking for %s", s.ID, needle, c)
				}
			}
		}
	}
}
