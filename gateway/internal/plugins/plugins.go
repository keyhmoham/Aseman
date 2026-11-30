// Package plugins serves the messenger plugins: one small program per network (and a
// generic one) that the app loads at runtime to draw what a network adds to a message.
//
// A plugin is a manifest and one JavaScript file. The app runs it headless in its own
// sandboxed runtime and draws what it returns with Flutter widgets (a JSON UI tree);
// the plugin never touches the network, the homeserver or a bridge. The gateway only
// stores and hashes them: the app checks the hash it was told against what it got.
package plugins

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"regexp"
	"sort"
)

// Manifest says what a plugin is and what it may do.
type Manifest struct {
	ID      string `json:"id"`
	Name    string `json:"name"`
	Version string `json:"version"`
	// Networks are the platform ids this plugin draws messages of; "*" is every network.
	Networks []string `json:"networks"`
	Runtime  string   `json:"runtime"` // quickjs
	Entry    string   `json:"entry"`   // the JavaScript file
	// Hooks are the functions the plugin defines (renderMessage, onAction, composerActions).
	Hooks []string `json:"hooks"`
	// Capabilities are what the plugin asks the host to be allowed to do on its behalf.
	Capabilities []string `json:"capabilities"`
}

// Plugin is a manifest with its code and hash.
type Plugin struct {
	Manifest Manifest
	Code     []byte
	// Hash is the SHA-256 of the manifest and the code, in hex. It changes when either does.
	Hash string
}

// Registry holds the plugins.
type Registry struct{ byID map[string]*Plugin }

var idPattern = regexp.MustCompile(`^[a-z][a-z0-9_-]{1,31}$`)

// allowedCaps is every capability a plugin can ask for. The host grants the ones it
// understands; a plugin asking for anything else is not loaded.
var allowedCaps = map[string]bool{
	"messenger.render":   true, // draw a message
	"messenger.vote":     true, // vote on a poll the person tapped
	"messenger.react":    true, // react to a message the person tapped
	"messenger.open_url": true, // open a link the person tapped
	"messenger.copy":     true,
	"messenger.composer": true, // add entries to the attach menu
}

var allowedHooks = map[string]bool{"renderMessage": true, "onAction": true, "composerActions": true}

// Load reads every directory of fsys that holds a manifest.json.
func Load(fsys fs.FS) (*Registry, error) {
	entries, err := fs.ReadDir(fsys, ".")
	if err != nil {
		return nil, err
	}
	r := &Registry{byID: map[string]*Plugin{}}
	for _, e := range entries {
		if !e.IsDir() {
			continue
		}
		raw, err := fs.ReadFile(fsys, e.Name()+"/manifest.json")
		if err != nil {
			continue
		}
		var m Manifest
		if err := json.Unmarshal(raw, &m); err != nil {
			return nil, fmt.Errorf("plugin %s: bad manifest: %w", e.Name(), err)
		}
		if err := validate(&m, e.Name()); err != nil {
			return nil, fmt.Errorf("plugin %s: %w", e.Name(), err)
		}
		code, err := fs.ReadFile(fsys, e.Name()+"/"+m.Entry)
		if err != nil {
			return nil, fmt.Errorf("plugin %s: %w", e.Name(), err)
		}
		sum := sha256.New()
		sum.Write(raw)
		sum.Write(code)
		r.byID[m.ID] = &Plugin{Manifest: m, Code: code, Hash: hex.EncodeToString(sum.Sum(nil))}
	}
	return r, nil
}

func validate(m *Manifest, dir string) error {
	switch {
	case !idPattern.MatchString(m.ID) || m.ID != dir:
		return errors.New("the id must be lowercase letters, digits, - and _, and match its directory")
	case m.Runtime != "quickjs":
		return fmt.Errorf("unknown runtime %q", m.Runtime)
	case m.Entry == "" || m.Entry != "main.js":
		return errors.New("the entry must be main.js")
	case len(m.Networks) == 0:
		return errors.New("it must say which networks it is for")
	case m.Version == "":
		return errors.New("it must have a version")
	}
	for _, h := range m.Hooks {
		if !allowedHooks[h] {
			return fmt.Errorf("unknown hook %q", h)
		}
	}
	for _, c := range m.Capabilities {
		if !allowedCaps[c] {
			return fmt.Errorf("unknown capability %q", c)
		}
	}
	return nil
}

// Summary is what the app is told about a plugin before it fetches it.
type Summary struct {
	Manifest
	Hash string `json:"hash"`
	Size int    `json:"size"`
}

// List says every plugin, by id.
func (r *Registry) List() []Summary {
	out := make([]Summary, 0, len(r.byID))
	for _, p := range r.byID {
		out = append(out, Summary{Manifest: p.Manifest, Hash: p.Hash, Size: len(p.Code)})
	}
	sort.Slice(out, func(i, j int) bool { return out[i].ID < out[j].ID })
	return out
}

// Get returns one plugin.
func (r *Registry) Get(id string) (*Plugin, bool) {
	p, ok := r.byID[id]
	return p, ok
}
