package dbsetup

import (
	"context"
	"os"
	"strings"
	"testing"

	"github.com/jackc/pgx/v5"
)

func TestParseDecodesAndDefaults(t *testing.T) {
	c, err := Parse("postgresql://postgres.abcd:p%40ss%3Aw%2Frd%25@aws-0-eu-central-1.pooler.supabase.com:5432/postgres")
	if err != nil {
		t.Fatal(err)
	}
	if c.User != "postgres.abcd" || c.Password != "p@ss:w/rd%" || c.Host != "aws-0-eu-central-1.pooler.supabase.com" || c.Port != "5432" || c.Database != "postgres" {
		t.Fatalf("%+v", c)
	}
	if c.Tenant() != "abcd" || c.LoginFor("aseman_synapse") != "aseman_synapse.abcd" || c.SSLMode() != "require" {
		t.Fatalf("pooler: tenant=%q login=%q ssl=%q", c.Tenant(), c.LoginFor("aseman_synapse"), c.SSLMode())
	}
	d, err := Parse("postgres://u:p@db:5432")
	if err != nil || d.Database != "postgres" || d.Tenant() != "" || d.LoginFor("aseman_x") != "aseman_x" || d.SSLMode() != "prefer" {
		t.Fatalf("plain server: %+v %v", d, err)
	}
	// A dot in a plain server's user is not a Supabase tenant.
	if e, _ := Parse("postgres://my.user:p@db.internal/app"); e.Tenant() != "" {
		t.Fatal("only Supabase's pooler appends a project reference")
	}
}

func TestParseRefusesWithoutLeakingThePassword(t *testing.T) {
	for _, bad := range []string{"", "mysql://u:p@h/db", "postgres://h/db", "postgres://u@h/db", "postgres://u:s3cret@h:99999999999/db%zz"} {
		_, err := Parse(bad)
		if err == nil {
			t.Errorf("%q should be refused", bad)
			continue
		}
		if strings.Contains(err.Error(), "s3cret") {
			t.Errorf("the error leaks the password: %v", err)
		}
	}
}

func TestTransactionPoolerIsRefused(t *testing.T) {
	c, _ := Parse("postgres://postgres.abcd:p@aws-0-eu-central-1.pooler.supabase.com:6543/postgres")
	if err := c.Validate(); err == nil || !strings.Contains(err.Error(), "5432") {
		t.Fatalf("port 6543 on Supabase must be refused with the way out: %v", err)
	}
	d, _ := Parse("postgres://u:p@mydb.example.com:6543/postgres")
	if d.Validate() != nil {
		t.Fatal("6543 is nothing special elsewhere")
	}
}

func TestURIEscapesAndKeepsTLSSettings(t *testing.T) {
	c, _ := Parse("postgres://postgres.abcd:p@h.pooler.supabase.com:5432/postgres?sslmode=verify-full&sslrootcert=/ca.crt&application_name=x")
	u := c.URI("aseman_synapse.abcd", "a b/c")
	for _, want := range []string{"aseman_synapse.abcd:a%20b%2Fc@", "sslmode=verify-full", "sslrootcert=%2Fca.crt"} {
		if !strings.Contains(u, want) {
			t.Errorf("%s lacks %q", u, want)
		}
	}
	if strings.Contains(u, "application_name") {
		t.Error("only TLS parameters carry over")
	}
}

func TestADirectSupabaseHostGetsTheIPv6Hint(t *testing.T) {
	c, _ := Parse("postgres://postgres:p@db.abcd.supabase.co:5432/postgres")
	err := c.explain(context.DeadlineExceeded)
	if !strings.Contains(err.Error(), "Session pooler") {
		t.Fatalf("no hint: %v", err)
	}
}

// --- against a real server --------------------------------------------------

func adminConn(t *testing.T) *Conn {
	t.Helper()
	raw := os.Getenv("ASEMAN_TEST_ADMIN_DATABASE_URL")
	if raw == "" {
		t.Skip("needs ASEMAN_TEST_ADMIN_DATABASE_URL, an administrator of a throwaway PostgreSQL (CREATEROLE is enough; superuser is not needed)")
	}
	c, err := Parse(raw)
	if err != nil {
		t.Fatal(err)
	}
	return c
}

func TestSetupMakesIsolatedRolesAndIsRepeatable(t *testing.T) {
	c := adminConn(t)
	ctx := context.Background()
	names := []string{"t_synapse", "t_bridge"}
	first, err := Setup(ctx, c, names, nil)
	if err != nil {
		t.Fatal(err)
	}
	again, err := Setup(ctx, c, names, nil)
	if err != nil {
		t.Fatal(err)
	}
	if first.Services["t_synapse"].Password != again.Services["t_synapse"].Password {
		t.Fatal("a second start must not change a password (the running services hold it)")
	}

	a, err := pgx.Connect(ctx, first.Services["t_synapse"].URI)
	if err != nil {
		t.Fatal(err)
	}
	defer a.Close(ctx)
	b, err := pgx.Connect(ctx, first.Services["t_bridge"].URI)
	if err != nil {
		t.Fatal(err)
	}
	defer b.Close(ctx)

	// Each lands in its own schema without asking, and can make tables there.
	if _, err := a.Exec(ctx, `CREATE TABLE IF NOT EXISTS version (v int)`); err != nil {
		t.Fatal(err)
	}
	var seen bool
	// The check mautrix's dbutil makes: by name, in information_schema, no schema filter.
	if err := b.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM information_schema.tables WHERE table_name='version')`).Scan(&seen); err != nil {
		t.Fatal(err)
	}
	if seen {
		t.Fatal("a bridge must not see another service's tables: its upgrade check would think it is already installed")
	}
	// ...and cannot reach into them.
	if _, err := b.Exec(ctx, `SELECT * FROM t_synapse.version`); err == nil {
		t.Fatal("a service must have no privilege on another's schema")
	}
	if _, err := b.Exec(ctx, `CREATE TABLE public.escape (x int)`); err == nil {
		t.Fatal("a service must not be able to write to public (Supabase exposes it through its API)")
	}

	// The secrets table is for the entrypoint only.
	if _, err := a.Exec(ctx, `SELECT * FROM `+AdminSchema+`.kv`); err == nil {
		t.Fatal("a service must not read the secrets")
	}
}

func TestKVNeverOverwrites(t *testing.T) {
	c := adminConn(t)
	ctx := context.Background()
	db, err := c.Dial(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close(ctx)
	_, _ = db.Exec(ctx, `DELETE FROM `+AdminSchema+`.kv WHERE name LIKE 'test_%'`)
	if _, ok, err := KVGet(ctx, db, "test_a"); err != nil || ok {
		t.Fatalf("empty: %v %v", ok, err)
	}
	if got, err := KVSet(ctx, db, "test_a", "first"); err != nil || got != "first" {
		t.Fatalf("%q %v", got, err)
	}
	if got, err := KVSet(ctx, db, "test_a", "second"); err != nil || got != "first" {
		t.Fatalf("a stored secret was replaced: %q %v", got, err)
	}
	r1, _ := KVRandom(ctx, db, "test_r")
	r2, _ := KVRandom(ctx, db, "test_r")
	if len(r1) != 64 || r1 != r2 {
		t.Fatalf("random must be made once: %q %q", r1, r2)
	}
	if _, _, err := KVGet(ctx, db, "bad name; drop"); err == nil {
		t.Fatal("names are validated")
	}
}
