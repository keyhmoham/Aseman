package plugins_test

import (
	"crypto/sha256"
	"encoding/hex"
	"os/exec"
	"strings"
	"testing"
	"testing/fstest"

	gatewayplugins "github.com/keyhmoham/aseman/gateway/plugins"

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
	if strings.Join(got, ",") != "discord,generic,telegram,whatsapp" {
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
