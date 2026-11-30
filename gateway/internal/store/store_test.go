package store

import (
	"os"
	"path/filepath"
	"sync"
	"testing"
	"time"
)

func TestStorePersistsAcrossReopen(t *testing.T) {
	path := filepath.Join(t.TempDir(), "sub", "state.json")
	s, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	at := time.Now().UTC().Truncate(time.Second)
	if err := s.Update("acct", func(u *User) {
		u.Registered = true
		u.AgentAccess = map[string]time.Time{"!room:x": at}
	}); err != nil {
		t.Fatal(err)
	}
	again, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	again.View("acct", func(u *User) {
		if !u.Registered || !u.AgentAccess["!room:x"].Equal(at) {
			t.Fatalf("lost state: %+v", u)
		}
	})
	if fi, _ := os.Stat(path); fi.Mode().Perm() != 0o600 {
		t.Fatalf("state must be private, got %v", fi.Mode())
	}
}

func TestViewOfAnUnknownAccountIsEmptyAndDoesNotCreateIt(t *testing.T) {
	s, _ := Open(filepath.Join(t.TempDir(), "s.json"))
	s.View("nobody", func(u *User) {
		if u.Registered || len(u.AgentAccess) != 0 {
			t.Fatal("must be empty")
		}
	})
	if len(s.Accounts()) != 0 {
		t.Fatal("View must not create accounts")
	}
}

func TestCorruptFileIsAnErrorNotSilentlyDiscarded(t *testing.T) {
	path := filepath.Join(t.TempDir(), "s.json")
	_ = os.WriteFile(path, []byte("{not json"), 0o600)
	if _, err := Open(path); err == nil {
		t.Fatal("a corrupt state file must not be silently replaced")
	}
}

func TestConcurrentUpdatesAreSafe(t *testing.T) {
	s, _ := Open(filepath.Join(t.TempDir(), "s.json"))
	var wg sync.WaitGroup
	for i := 0; i < 20; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			_ = s.Update("a", func(u *User) {
				if u.AgentAccess == nil {
					u.AgentAccess = map[string]time.Time{}
				}
				u.AgentAccess["r"] = time.Now()
			})
		}()
	}
	wg.Wait()
	if len(s.Accounts()) != 1 {
		t.Fatal("want one account")
	}
}
