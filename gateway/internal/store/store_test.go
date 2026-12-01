package store

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"sync"
	"testing"
	"time"

	"github.com/jackc/pgx/v5"
)

// The persistence tests need the gateway's own login (`aseman-gateway dbsetup gateway`
// makes it, with its schema): ASEMAN_TEST_DATABASE_URL. Without one they skip (the image build has none).
func testDSN(t *testing.T) string {
	t.Helper()
	dsn := os.Getenv("ASEMAN_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("needs ASEMAN_TEST_DATABASE_URL, a PostgreSQL where the gateway schema may be made")
	}
	ctx := context.Background()
	c, err := pgx.Connect(ctx, dsn)
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close(ctx)
	if _, err := c.Exec(ctx, `DROP TABLE IF EXISTS gateway.agent_access, gateway.users`); err != nil {
		t.Fatal(err)
	}
	return dsn
}

func open(t *testing.T, dsn, legacy string) *Store {
	t.Helper()
	s, err := Open(context.Background(), dsn, legacy)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(s.Close)
	return s
}

func TestStorePersistsAcrossReopen(t *testing.T) {
	dsn := testDSN(t)
	s := open(t, dsn, "")
	at := time.Now().UTC().Truncate(time.Millisecond)
	if err := s.Update("acct", func(u *User) {
		u.Registered = true
		u.AgentAccess = map[string]time.Time{"!room:x": at, "!gone:x": at}
	}); err != nil {
		t.Fatal(err)
	}
	// Taking access away must be remembered too.
	if err := s.Update("acct", func(u *User) { delete(u.AgentAccess, "!gone:x") }); err != nil {
		t.Fatal(err)
	}
	again := open(t, dsn, "")
	again.View("acct", func(u *User) {
		if !u.Registered || !u.AgentAccess["!room:x"].Equal(at) {
			t.Fatalf("lost state: %+v", u)
		}
		if _, ok := u.AgentAccess["!gone:x"]; ok || len(u.AgentAccess) != 1 {
			t.Fatalf("revoked access came back: %+v", u.AgentAccess)
		}
		if u.CreatedAt.IsZero() {
			t.Fatal("created_at lost")
		}
	})
	// Removing the last chat clears them all.
	if err := again.Update("acct", func(u *User) { u.AgentAccess = nil }); err != nil {
		t.Fatal(err)
	}
	third := open(t, dsn, "")
	third.View("acct", func(u *User) {
		if len(u.AgentAccess) != 0 {
			t.Fatalf("access not cleared: %+v", u.AgentAccess)
		}
	})
}

func TestImportsTheOldStateFileOnce(t *testing.T) {
	dsn := testDSN(t)
	path := filepath.Join(t.TempDir(), "state.json")
	at := time.Now().UTC().Truncate(time.Second)
	old, _ := json.Marshal(legacyState{Users: map[string]*User{
		"old": {Registered: true, AgentAccess: map[string]time.Time{"!r:x": at}, CreatedAt: at},
	}})
	if err := os.WriteFile(path, old, 0o600); err != nil {
		t.Fatal(err)
	}
	s := open(t, dsn, path)
	s.View("old", func(u *User) {
		if !u.Registered || !u.AgentAccess["!r:x"].Equal(at) || !u.CreatedAt.Equal(at) {
			t.Fatalf("not imported: %+v", u)
		}
	})
	if _, err := os.Stat(path); err == nil {
		t.Fatal("the old file must be set aside once imported")
	}
	if _, err := os.Stat(path + ".imported"); err != nil {
		t.Fatal("the old file must be kept as .imported")
	}
	// A reopen finds it in the database, not in the file.
	open(t, dsn, path).View("old", func(u *User) {
		if !u.Registered {
			t.Fatal("lost after import")
		}
	})
}

func TestACorruptOldFileIsAnErrorNotSilentlyDiscarded(t *testing.T) {
	dsn := testDSN(t)
	path := filepath.Join(t.TempDir(), "s.json")
	_ = os.WriteFile(path, []byte("{not json"), 0o600)
	if _, err := Open(context.Background(), dsn, path); err == nil {
		t.Fatal("a corrupt state file must not be silently replaced")
	}
}

func TestADatabaseWithAccountsIsNotOverwrittenByAnOldFile(t *testing.T) {
	dsn := testDSN(t)
	s := open(t, dsn, "")
	if err := s.Update("current", func(u *User) { u.Registered = true }); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(t.TempDir(), "state.json")
	_ = os.WriteFile(path, []byte(`{"users":{"stale":{"registered":true}}}`), 0o600)
	again := open(t, dsn, path)
	if len(again.Accounts()) != 1 {
		t.Fatalf("the old file must not be merged into a live database: %v", again.Accounts())
	}
	if _, err := os.Stat(path); err != nil {
		t.Fatal("and must be left where it is")
	}
}

func TestAFailedWriteChangesNothing(t *testing.T) {
	dsn := testDSN(t)
	s := open(t, dsn, "")
	_ = s.Update("a", func(u *User) { u.Registered = true })
	s.pool.Close() // the database "goes away"
	if err := s.Update("a", func(u *User) { u.Registered = false }); err == nil {
		t.Fatal("must report the failed write")
	}
	s.View("a", func(u *User) {
		if !u.Registered {
			t.Fatal("a state that was never saved must not be visible")
		}
	})
}

func TestViewOfAnUnknownAccountIsEmptyAndDoesNotCreateIt(t *testing.T) {
	s := NewMemory()
	s.View("nobody", func(u *User) {
		if u.Registered || len(u.AgentAccess) != 0 {
			t.Fatal("must be empty")
		}
	})
	if len(s.Accounts()) != 0 {
		t.Fatal("View must not create accounts")
	}
}

func TestConcurrentUpdatesAreSafe(t *testing.T) {
	for name, s := range map[string]*Store{"memory": NewMemory()} {
		t.Run(name, func(t *testing.T) { concurrent(t, s) })
	}
	if os.Getenv("ASEMAN_TEST_DATABASE_URL") != "" {
		t.Run("postgres", func(t *testing.T) { concurrent(t, open(t, testDSN(t), "")) })
	}
}

func concurrent(t *testing.T, s *Store) {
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
