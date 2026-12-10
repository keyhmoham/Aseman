// Package store keeps the gateway's own durable state in PostgreSQL.
//
// Matrix holds the conversations; this holds only what the gateway itself
// must remember across restarts: which people it has set up, which chats a
// person let their agents read, and which remote accounts they have.
//
// The state lives in the "gateway" schema of the container's database (a
// Supabase project, normally; see container/lib/postgres.sh). Every name is
// schema-qualified, so nothing depends on the connection's search_path, which a
// connection pooler may not carry over.
package store

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"sync"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// Schema is the PostgreSQL schema the gateway owns.
const Schema = "gateway"

// User is what the gateway remembers about one Decillion account.
type User struct {
	// Registered: the person's Matrix user exists on the homeserver.
	Registered bool `json:"registered"`
	// AgentAccess maps a Matrix room id to when the person let their agents
	// read that chat. Absent means no access: the default.
	AgentAccess map[string]time.Time `json:"agent_access,omitempty"`
	CreatedAt   time.Time            `json:"created_at"`
}

func (u *User) clone() *User {
	c := *u
	if u.AgentAccess != nil {
		c.AgentAccess = make(map[string]time.Time, len(u.AgentAccess))
		for k, v := range u.AgentAccess {
			c.AgentAccess[k] = v
		}
	}
	return &c
}

// legacyState is the whole of the old state.json file.
type legacyState struct {
	Users map[string]*User `json:"users"`
}

// Store is a mutex-guarded copy of every account's state, written through to
// PostgreSQL on each change. The gateway is the only writer (one container, one
// gateway), so the copy never goes stale and reads never touch the network.
type Store struct {
	mu    sync.Mutex
	pool  *pgxpool.Pool // nil: in memory only (tests)
	users map[string]*User

	// payments is the in-memory copy used when there is no database (tests). With a
	// database, payments are always read from it: money records are never cached.
	pmu      sync.Mutex
	payments map[string]Payment
}

// NewMemory is a store that keeps nothing across restarts, for tests.
func NewMemory() *Store { return &Store{users: map[string]*User{}} }

const writeTimeout = 10 * time.Second

var migrations = []string{
	`CREATE TABLE IF NOT EXISTS gateway.users (
		account    text        PRIMARY KEY,
		registered boolean     NOT NULL DEFAULT false,
		created_at timestamptz NOT NULL
	)`,
	`CREATE TABLE IF NOT EXISTS gateway.agent_access (
		account    text        NOT NULL REFERENCES gateway.users (account) ON DELETE CASCADE,
		room_id    text        NOT NULL,
		granted_at timestamptz NOT NULL,
		PRIMARY KEY (account, room_id)
	)`,
}

// Open connects to the database at dsn, makes the tables when they are not
// there, and loads every account. When legacyPath names an old state.json and
// the database has no accounts yet, its accounts are imported once and the file
// is renamed to <path>.imported.
func Open(ctx context.Context, dsn, legacyPath string) (*Store, error) {
	cfg, err := pgxpool.ParseConfig(dsn)
	if err != nil {
		return nil, fmt.Errorf("the gateway's database address is not valid: %w", err)
	}
	// The gateway makes few, short queries; a small pool is kind to a shared
	// database that caps connections.
	cfg.MaxConns = 4
	cfg.MinConns = 0
	cfg.MaxConnIdleTime = 5 * time.Minute
	cfg.HealthCheckPeriod = time.Minute
	pool, err := pgxpool.NewWithConfig(ctx, cfg)
	if err != nil {
		return nil, err
	}
	s := &Store{pool: pool, users: map[string]*User{}}
	if err := s.init(ctx); err != nil {
		pool.Close()
		return nil, err
	}
	if legacyPath != "" {
		if err := s.importLegacy(ctx, legacyPath); err != nil {
			pool.Close()
			return nil, err
		}
	}
	return s, nil
}

// Close releases the database connections.
func (s *Store) Close() {
	if s.pool != nil {
		s.pool.Close()
	}
}

func (s *Store) init(ctx context.Context) error {
	for _, m := range append(append([]string(nil), migrations...), paymentMigrations...) {
		if _, err := s.pool.Exec(ctx, m); err != nil {
			return fmt.Errorf("making the gateway's tables: %w", err)
		}
	}
	rows, err := s.pool.Query(ctx, `SELECT account, registered, created_at FROM gateway.users`)
	if err != nil {
		return err
	}
	for rows.Next() {
		var account string
		u := &User{}
		if err := rows.Scan(&account, &u.Registered, &u.CreatedAt); err != nil {
			rows.Close()
			return err
		}
		s.users[account] = u
	}
	if err := rows.Err(); err != nil {
		return err
	}
	acc, err := s.pool.Query(ctx, `SELECT account, room_id, granted_at FROM gateway.agent_access`)
	if err != nil {
		return err
	}
	defer acc.Close()
	for acc.Next() {
		var account, room string
		var at time.Time
		if err := acc.Scan(&account, &room, &at); err != nil {
			return err
		}
		if u := s.users[account]; u != nil {
			if u.AgentAccess == nil {
				u.AgentAccess = map[string]time.Time{}
			}
			u.AgentAccess[room] = at
		}
	}
	return acc.Err()
}

func (s *Store) importLegacy(ctx context.Context, path string) error {
	b, err := os.ReadFile(path)
	switch {
	case errors.Is(err, os.ErrNotExist):
		return nil
	case err != nil:
		return err
	}
	if len(s.users) > 0 {
		return nil // the database is the truth; leave the old file alone
	}
	var old legacyState
	if len(b) > 0 {
		if err := json.Unmarshal(b, &old); err != nil {
			return errors.New("the old state file is corrupt: " + err.Error())
		}
	}
	for account, u := range old.Users {
		if u == nil {
			continue
		}
		if u.CreatedAt.IsZero() {
			u.CreatedAt = time.Now().UTC()
		}
		if err := s.write(ctx, account, u); err != nil {
			return fmt.Errorf("importing %s: %w", path, err)
		}
		s.users[account] = u
	}
	// Only now is it safe to set the file aside: a failed import leaves it for the next start.
	if err := os.Rename(path, path+".imported"); err != nil {
		return nil // read-only disk: the database already has everything, and is not empty next time
	}
	return nil
}

// write makes the database say what u says, in one transaction.
func (s *Store) write(ctx context.Context, account string, u *User) error {
	if s.pool == nil {
		return nil
	}
	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx) //nolint:errcheck // a no-op after Commit
	if _, err := tx.Exec(ctx, `INSERT INTO gateway.users (account, registered, created_at) VALUES ($1, $2, $3)
		ON CONFLICT (account) DO UPDATE SET registered = EXCLUDED.registered`, account, u.Registered, u.CreatedAt); err != nil {
		return err
	}
	rooms := make([]string, 0, len(u.AgentAccess))
	for room := range u.AgentAccess {
		rooms = append(rooms, room)
	}
	if _, err := tx.Exec(ctx, `DELETE FROM gateway.agent_access WHERE account = $1 AND NOT (room_id = ANY($2))`, account, rooms); err != nil {
		return err
	}
	batch := &pgx.Batch{}
	for room, at := range u.AgentAccess {
		batch.Queue(`INSERT INTO gateway.agent_access (account, room_id, granted_at) VALUES ($1, $2, $3)
			ON CONFLICT (account, room_id) DO UPDATE SET granted_at = EXCLUDED.granted_at`, account, room, at)
	}
	br := tx.SendBatch(ctx, batch)
	for range u.AgentAccess {
		if _, err := br.Exec(); err != nil {
			br.Close()
			return err
		}
	}
	if err := br.Close(); err != nil {
		return err
	}
	return tx.Commit(ctx)
}

// View reads one user under the lock; fn gets a copy-safe view and must not keep it.
func (s *Store) View(account string, fn func(u *User)) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u := s.users[account]
	if u == nil {
		u = &User{}
	}
	fn(u)
}

// Update changes one user (created when missing) and persists the result. When
// the database refuses the write, nothing changes: the next read sees the old state.
func (s *Store) Update(account string, fn func(u *User)) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	var next *User
	if cur := s.users[account]; cur != nil {
		next = cur.clone()
	} else {
		next = &User{CreatedAt: time.Now().UTC()}
	}
	fn(next)
	ctx, cancel := context.WithTimeout(context.Background(), writeTimeout)
	defer cancel()
	if err := s.write(ctx, account, next); err != nil {
		return fmt.Errorf("saving the gateway's state: %w", err)
	}
	s.users[account] = next
	return nil
}

// Accounts lists every account the gateway knows.
func (s *Store) Accounts() []string {
	s.mu.Lock()
	defer s.mu.Unlock()
	out := make([]string, 0, len(s.users))
	for id := range s.users {
		out = append(out, id)
	}
	return out
}
