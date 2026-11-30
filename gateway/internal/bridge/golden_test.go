package bridge

import (
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// These tests read what the real bridges answered (testdata/golden, see its
// README) rather than fixtures written by hand: a field the bridge names
// differently, or sends in another shape, fails here instead of for a person.

func goldenFiles(t *testing.T, pattern string) []string {
	t.Helper()
	files, err := filepath.Glob(filepath.Join("testdata", "golden", "*", pattern))
	if err != nil || len(files) == 0 {
		t.Fatalf("no golden files for %s: %v", pattern, err)
	}
	return files
}

func platformOf(path string) string { return filepath.Base(filepath.Dir(path)) }

func TestEveryBridgesWhoamiIsUnderstood(t *testing.T) {
	for _, f := range goldenFiles(t, "whoami.v3.json") {
		raw, _ := os.ReadFile(f)
		var w rawWhoami
		if err := json.Unmarshal(raw, &w); err != nil {
			t.Fatalf("%s: %v", platformOf(f), err)
		}
		if len(w.Flows) == 0 {
			t.Errorf("%s: no login flows read", platformOf(f))
		}
		for _, fl := range w.Flows {
			if fl.ID == "" || fl.Name == "" {
				t.Errorf("%s: a flow has no id or name: %+v", platformOf(f), fl)
			}
		}
		if w.Network.ID == "" || w.Network.DisplayName == "" {
			t.Errorf("%s: the network is not named: %+v", platformOf(f), w.Network)
		}
	}
}

func TestEveryBridgesFirstLoginStepIsUnderstood(t *testing.T) {
	valid := map[string]bool{"user_input": true, "display_and_wait": true, "cookies": true, "client_http": true, "webauthn": true, "complete": true}
	seen := map[string]int{}
	for _, f := range goldenFiles(t, "start.*.json") {
		name := platformOf(f) + "/" + strings.TrimSuffix(strings.TrimPrefix(filepath.Base(f), "start."), ".json")
		raw, _ := os.ReadFile(f)
		if len(strings.TrimSpace(string(raw))) == 0 {
			continue // see the README: a bridge that answered nothing
		}
		var r rawStep
		if err := json.Unmarshal(raw, &r); err != nil {
			t.Fatalf("%s: the step cannot be read: %v", name, err)
		}
		s := stepOf(&r)
		seen[s.Type]++
		if !valid[s.Type] || s.StepID == "" || s.ProcessID == "" {
			t.Errorf("%s: incomplete step %+v", name, s)
		}
		switch s.Type {
		case "user_input":
			if len(s.Fields) == 0 {
				t.Errorf("%s: a form without fields", name)
			}
			for _, fl := range s.Fields {
				if fl.ID == "" || fl.Type == "" || fl.Name == "" {
					t.Errorf("%s: field not understood: %+v", name, fl)
				}
				if fl.Type == "select" && len(fl.Options) == 0 {
					t.Errorf("%s: a select with no options: %+v", name, fl)
				}
				for _, o := range fl.Options {
					if o.ID == "" || o.Name == "" {
						t.Errorf("%s: an option without an id or a name: %+v", name, o)
					}
				}
			}
		case "display_and_wait":
			if s.Display == nil || s.Display.Kind == "" {
				t.Errorf("%s: nothing to display", name)
			}
		case "cookies":
			c := s.Cookies
			if c == nil || c.URL == "" || len(c.Fields) == 0 {
				t.Fatalf("%s: a web-page step without a page or fields: %+v", name, c)
			}
			for _, fl := range c.Fields {
				if fl.ID == "" || len(fl.Sources) == 0 {
					t.Errorf("%s: cookie field without sources: %+v", name, fl)
				}
				for _, src := range fl.Sources {
					if src.Type == "" || src.Name == "" {
						t.Errorf("%s: cookie source not understood: %+v", name, src)
					}
				}
			}
		}
	}
	for _, kind := range []string{"user_input", "cookies", "display_and_wait"} {
		if seen[kind] == 0 {
			t.Errorf("no real %s step was read", kind)
		}
	}
}

// IRC (a newer bridge, on the v4 API) sends options as {value, label:{text}} and names as {key, text}.
func TestSelectOptionsOfANewerBridgeAreRead(t *testing.T) {
	raw, err := os.ReadFile("testdata/golden/irc/start.nick.json")
	if err != nil {
		t.Fatal(err)
	}
	var r rawStep
	if err := json.Unmarshal(raw, &r); err != nil {
		t.Fatal(err)
	}
	f := stepOf(&r).Fields[0]
	ids := map[string]bool{}
	for _, o := range f.Options {
		ids[o.ID] = true
		if o.Name != Text(o.ID) {
			t.Errorf("option %+v", o)
		}
	}
	if f.Name != "IRC network" || !ids["local"] || !ids["libera"] || len(f.Options) != 5 {
		t.Fatalf("%+v", f)
	}
}

// A select's options arrive as plain strings, and a default as default_value.
func TestSelectOptionsAndDefaultsOfTheRealBridgeShape(t *testing.T) {
	const step = `{"login_id":"x","type":"user_input","step_id":"s","instructions":"Pick",
	  "user_input":{"fields":[{"type":"select","id":"network","name":"Network","description":"",
	  "default_value":"libera","options":["libera","oftc"]},
	  {"type":"username","id":"nick","name":"Nick","description":"","default_value":""}]}}`
	var r rawStep
	if err := json.Unmarshal([]byte(step), &r); err != nil {
		t.Fatal(err)
	}
	s := stepOf(&r)
	f := s.Fields[0]
	if f.Default != "libera" || len(f.Options) != 2 || f.Options[1].ID != "oftc" || f.Options[1].Name != "oftc" {
		t.Fatalf("select read wrongly: %+v", f)
	}
	out, _ := json.Marshal(s)
	var back struct {
		Fields []struct {
			Default string                      `json:"default"`
			Options []struct{ ID, Name string } `json:"options"`
		} `json:"fields"`
	}
	if err := json.Unmarshal(out, &back); err != nil || back.Fields[0].Default != "libera" || back.Fields[0].Options[0].ID != "libera" {
		t.Fatalf("what clients get is wrong: %s (%v)", out, err)
	}
}
