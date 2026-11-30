// Package store keeps the gateway's own durable state in one JSON file.
//
// Matrix holds the conversations; this holds only what the gateway itself
// must remember across restarts: which people it has set up, which chats a
// person let their agents read, and which remote accounts they have.
package store

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"sync"
	"time"
)

// User is what the gateway remembers about one Decillion account.
type User struct {
	// Registered: the person's Matrix user exists on the homeserver.
	Registered bool `json:"registered"`
	// AgentAccess maps a Matrix room id to when the person let their agents
	// read that chat. Absent means no access: the default.
	AgentAccess map[string]time.Time `json:"agent_access,omitempty"`
	CreatedAt   time.Time            `json:"created_at"`
}

// State is the whole file.
type State struct {
	Users map[string]*User `json:"users"`
}

// Store is a mutex-guarded State persisted on every change.
type Store struct {
	mu    sync.Mutex
	path  string
	state State
}

// Open loads the file at path, or starts empty when there is none.
func Open(path string) (*Store, error) {
	s := &Store{path: path, state: State{Users: map[string]*User{}}}
	b, err := os.ReadFile(path)
	switch {
	case errors.Is(err, os.ErrNotExist):
		return s, nil
	case err != nil:
		return nil, err
	}
	if len(b) == 0 {
		return s, nil
	}
	if err := json.Unmarshal(b, &s.state); err != nil {
		return nil, errors.New("state file is corrupt: " + err.Error())
	}
	if s.state.Users == nil {
		s.state.Users = map[string]*User{}
	}
	return s, nil
}

// View reads one user under the lock; fn gets a copy-safe view and must not keep it.
func (s *Store) View(account string, fn func(u *User)) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u := s.state.Users[account]
	if u == nil {
		u = &User{}
	}
	fn(u)
}

// Update changes one user (created when missing) and persists the result.
func (s *Store) Update(account string, fn func(u *User)) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	u := s.state.Users[account]
	if u == nil {
		u = &User{CreatedAt: time.Now().UTC()}
		s.state.Users[account] = u
	}
	fn(u)
	return s.saveLocked()
}

// Accounts lists every account the gateway knows.
func (s *Store) Accounts() []string {
	s.mu.Lock()
	defer s.mu.Unlock()
	out := make([]string, 0, len(s.state.Users))
	for id := range s.state.Users {
		out = append(out, id)
	}
	return out
}

// saveLocked writes atomically: a crash never leaves a half-written file.
func (s *Store) saveLocked() error {
	if err := os.MkdirAll(filepath.Dir(s.path), 0o700); err != nil {
		return err
	}
	b, err := json.MarshalIndent(&s.state, "", "  ")
	if err != nil {
		return err
	}
	tmp, err := os.CreateTemp(filepath.Dir(s.path), ".state-*")
	if err != nil {
		return err
	}
	name := tmp.Name()
	if _, err := tmp.Write(b); err != nil {
		tmp.Close()
		os.Remove(name)
		return err
	}
	if err := tmp.Sync(); err != nil {
		tmp.Close()
		os.Remove(name)
		return err
	}
	if err := tmp.Close(); err != nil {
		os.Remove(name)
		return err
	}
	if err := os.Chmod(name, 0o600); err != nil {
		os.Remove(name)
		return err
	}
	return os.Rename(name, s.path)
}
