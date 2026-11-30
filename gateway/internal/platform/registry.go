package platform

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"sort"
	"sync"

	"github.com/keyhmoham/aseman/gateway/internal/bridge"
)

var (
	regMu    sync.Mutex
	registry = map[string]Adapter{}
	order    []string
)

func register(a Adapter) {
	regMu.Lock()
	defer regMu.Unlock()
	id := a.Spec().ID
	if _, dup := registry[id]; dup {
		panic("platform registered twice: " + id)
	}
	registry[id] = a
	order = append(order, id)
}

// All returns every known platform, in a stable order: supported first.
func All() []Adapter {
	regMu.Lock()
	defer regMu.Unlock()
	out := make([]Adapter, 0, len(order))
	for _, id := range order {
		out = append(out, registry[id])
	}
	rank := map[Support]int{Supported: 0, Experimental: 1, Unsupported: 2}
	sort.SliceStable(out, func(i, j int) bool { return rank[out[i].Spec().Support] < rank[out[j].Spec().Support] })
	return out
}

// Get finds a platform by id.
func Get(id string) (Adapter, bool) {
	regMu.Lock()
	defer regMu.Unlock()
	a, ok := registry[id]
	return a, ok
}

// Live is the set of bridges this container runs: a client for each.
type Live struct {
	prov map[string]bridge.Provisioner
}

// LoadEntries reads bridges.json. A missing file means no bridge is enabled.
func LoadEntries(path string) ([]bridge.Entry, error) {
	raw, err := os.ReadFile(path)
	if errors.Is(err, os.ErrNotExist) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	var entries []bridge.Entry
	if err := json.Unmarshal(raw, &entries); err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	return entries, nil
}

// Connect builds a client for every entry and refuses entries that name an
// unknown or unsupported platform, or a protocol that differs from the adapter's.
func Connect(entries []bridge.Entry) (*Live, error) {
	l := &Live{prov: map[string]bridge.Provisioner{}}
	for _, e := range entries {
		a, ok := Get(e.Platform)
		if !ok {
			return nil, fmt.Errorf("bridges.json names unknown platform %q", e.Platform)
		}
		if a.Spec().Support == Unsupported {
			return nil, fmt.Errorf("platform %q cannot be run: %s", e.Platform, a.Spec().Reason)
		}
		if e.Protocol == "" {
			e.Protocol = a.Spec().Protocol
		}
		if e.Protocol != a.Spec().Protocol {
			return nil, fmt.Errorf("platform %q speaks %s, not %s", e.Platform, a.Spec().Protocol, e.Protocol)
		}
		if _, dup := l.prov[e.Platform]; dup {
			return nil, fmt.Errorf("platform %q is listed twice", e.Platform)
		}
		if e.URL == "" || len(e.Secret) < 16 {
			return nil, fmt.Errorf("platform %q needs a url and a provisioning secret of at least 16 characters", e.Platform)
		}
		p, err := bridge.Connect(e)
		if err != nil {
			return nil, err
		}
		l.prov[e.Platform] = p
	}
	return l, nil
}

// Provisioner returns the client of an enabled platform.
func (l *Live) Provisioner(id string) (bridge.Provisioner, bool) {
	p, ok := l.prov[id]
	return p, ok
}

// Enabled lists the enabled platform ids.
func (l *Live) Enabled() []string {
	ids := make([]string, 0, len(l.prov))
	for id := range l.prov {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	return ids
}
