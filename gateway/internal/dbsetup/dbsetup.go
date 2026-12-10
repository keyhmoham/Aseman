// Package dbsetup prepares the one PostgreSQL database that every part of the
// container stores its data in: Synapse, the gateway and each mautrix bridge.
//
// The database is normally a Supabase project, whose rules shape everything here:
//
//   - There is one database and the provided role is not a superuser, so
//     nothing can CREATE DATABASE. Each service gets its own ROLE and its own
//     SCHEMA instead, and the role is given no privilege on any other schema.
//     (This isolation matters: mautrix looks for its "version" table by name in
//     information_schema, which lists every table the role can see.)
//   - A role's search_path is set on the ROLE, not through connection options,
//     which a pooler does not have to forward.
//   - Through Supabase's shared pooler (the only way in from an IPv4-only host
//     such as Render) the login of a custom role is "<role>.<project ref>".
//   - Passwords in the connection string are percent-encoded.
//   - The collation is not C, which Synapse refuses unless told otherwise.
//
// The same code works for any other PostgreSQL 14+ server (a compose service,
// RDS, ...), where none of those special cases apply.
package dbsetup

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"net"
	"net/url"
	"os"
	"regexp"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
)

// AdminSchema holds what only the container's entrypoint may read: the
// generated secrets and the values that must outlive a redeploy.
const AdminSchema = "buddy"

// Conn is a parsed connection URL.
type Conn struct {
	User, Password string
	Host, Port     string
	Database       string
	Params         url.Values
}

// EnvVars are the variables the URL may be in, first one wins.
var EnvVars = []string{"BUDDY_DATABASE_URL", "DATABASE_URL"}

// FromEnv reads the connection URL from the environment.
func FromEnv(get func(string) string) (*Conn, error) {
	for _, k := range EnvVars {
		if v := strings.TrimSpace(get(k)); v != "" {
			c, err := Parse(v)
			if err != nil {
				return nil, fmt.Errorf("%s: %w", k, err)
			}
			return c, nil
		}
	}
	return nil, fmt.Errorf("no database: set %s to the PostgreSQL connection string (Supabase: Connect → Session pooler)", EnvVars[0])
}

// Parse reads postgres://user:password@host:port/database?sslmode=…
// (postgresql:// too). The user and password are percent-decoded.
func Parse(raw string) (*Conn, error) {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil {
		// url.Parse echoes the whole string, password included; say nothing of it.
		return nil, errors.New("not a valid URL (a password with @ : / ? # % must be percent-encoded)")
	}
	if u.Scheme != "postgres" && u.Scheme != "postgresql" {
		return nil, errors.New("must start with postgresql:// or postgres://")
	}
	c := &Conn{Host: u.Hostname(), Port: u.Port(), Params: u.Query(), Database: strings.TrimPrefix(u.Path, "/")}
	if u.User != nil {
		c.User = u.User.Username()
		c.Password, _ = u.User.Password()
	}
	if c.Host == "" || c.User == "" || c.Password == "" {
		return nil, errors.New("must look like postgresql://user:password@host:port/database")
	}
	if c.Port == "" {
		c.Port = "5432"
	}
	if c.Database == "" {
		c.Database = "postgres"
	}
	return c, nil
}

// supabasePooler: Supabase's shared pooler (Supavisor).
func (c *Conn) supabasePooler() bool { return strings.HasSuffix(c.Host, ".pooler.supabase.com") }

// supabaseHost: any Supabase-hosted database address.
func (c *Conn) supabaseHost() bool {
	return c.supabasePooler() || (strings.HasPrefix(c.Host, "db.") && strings.HasSuffix(c.Host, ".supabase.co"))
}

// Tenant is the project reference that Supabase's shared pooler appends to every
// user name ("postgres.<ref>"); empty for a direct connection.
func (c *Conn) Tenant() string {
	if !c.supabasePooler() {
		return ""
	}
	if _, ref, ok := strings.Cut(c.User, "."); ok {
		return ref
	}
	return ""
}

// SSLMode is what the services connect with: what the URL says, else "require"
// for Supabase (which always offers TLS) and the drivers' own "prefer" elsewhere.
func (c *Conn) SSLMode() string {
	if v := c.Params.Get("sslmode"); v != "" {
		return v
	}
	if c.supabaseHost() {
		return "require"
	}
	return "prefer"
}

// Validate refuses a connection that is known not to work, with the way out.
func (c *Conn) Validate() error {
	if c.supabaseHost() && c.Port == "6543" {
		return errors.New("this is Supabase's transaction-mode pooler (port 6543), which cannot hold the session state " +
			"Synapse and the bridges use (prepared statements, per-role settings). Use the session pooler: the same host on port 5432")
	}
	return nil
}

// LoginFor is the user name a service role logs in with.
func (c *Conn) LoginFor(role string) string {
	if t := c.Tenant(); t != "" {
		return role + "." + t
	}
	return role
}

func (c *Conn) hostport() string { return net.JoinHostPort(c.Host, c.Port) }

// URI builds a connection URL for user/password at this server and database.
func (c *Conn) URI(user, password string) string {
	q := url.Values{}
	q.Set("sslmode", c.SSLMode())
	for _, k := range []string{"sslrootcert", "sslcert", "sslkey"} {
		if v := c.Params.Get(k); v != "" {
			q.Set(k, v)
		}
	}
	u := url.URL{Scheme: "postgres", User: url.UserPassword(user, password), Host: c.hostport(), Path: "/" + c.Database, RawQuery: q.Encode()}
	return u.String()
}

// AdminURI is the URL the provisioning connects with.
func (c *Conn) AdminURI() string { return c.URI(c.User, c.Password) }

// Dial opens the administrator's connection, explaining the failures people hit.
func (c *Conn) Dial(ctx context.Context) (*pgx.Conn, error) {
	if err := c.Validate(); err != nil {
		return nil, err
	}
	ctx, cancel := context.WithTimeout(ctx, 30*time.Second)
	defer cancel()
	conn, err := pgx.Connect(ctx, c.AdminURI())
	if err != nil {
		return nil, c.explain(err)
	}
	return conn, nil
}

// explain turns a connection failure into what to do about it.
func (c *Conn) explain(err error) error {
	msg := scrub(err.Error(), c)
	hint := ""
	switch {
	case strings.HasPrefix(c.Host, "db.") && strings.HasSuffix(c.Host, ".supabase.co"):
		hint = "db.<ref>.supabase.co is Supabase's direct connection, which is IPv6 only; Render and most hosts have no IPv6. " +
			"Use the Session pooler string (host aws-…pooler.supabase.com, port 5432, user postgres.<project ref>)"
	case strings.Contains(msg, "Tenant or user not found"):
		hint = "the pooler wants the user as postgres.<project ref>, exactly as Supabase's Connect panel shows it"
	case strings.Contains(msg, "password authentication failed"):
		hint = "wrong password; if it has special characters they must be percent-encoded in the URL (Supabase: Database settings → reset password)"
	case strings.Contains(msg, "no such host") || strings.Contains(msg, "network is unreachable"):
		hint = "the host cannot be reached from here"
	}
	if hint != "" {
		return fmt.Errorf("cannot connect to the database at %s: %s (%s)", c.hostport(), msg, hint)
	}
	return fmt.Errorf("cannot connect to the database at %s: %s", c.hostport(), msg)
}

// scrub removes the password from an error text.
func scrub(s string, c *Conn) string {
	for _, secret := range []string{c.Password, url.QueryEscape(c.Password), url.PathEscape(c.Password)} {
		if secret != "" {
			s = strings.ReplaceAll(s, secret, "***")
		}
	}
	return s
}

// ---------------------------------------------------------------------------
// The key-value table for secrets.

// migrateLegacyNames renames what versions before the Aseman → Buddy rename made:
// the "aseman" schema (the stored secrets and the homeserver's name) and the
// aseman_* roles of the services. Without it a database in use would be treated
// as a new one: new secrets, and a homeserver whose tables belong to roles that
// no longer log in. It changes nothing when there is nothing old, and never
// overwrites: if both an old and a new name exist, it leaves both and says so.
func migrateLegacyNames(ctx context.Context, db *pgx.Conn) error {
	exists := func(q string, args ...any) (bool, error) {
		var ok bool
		err := db.QueryRow(ctx, q, args...).Scan(&ok)
		return ok, err
	}
	const hasSchema = `SELECT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = $1)`
	oldSchema, err := exists(hasSchema, "aseman")
	if err != nil {
		return err
	}
	if oldSchema {
		newSchema, err := exists(hasSchema, AdminSchema)
		if err != nil {
			return err
		}
		if newSchema {
			fmt.Fprintf(os.Stderr, "dbsetup: both the old schema \"aseman\" and \"%s\" exist; leaving both. The secrets in \"aseman\" are NOT used.\n", AdminSchema)
		} else if _, err := db.Exec(ctx, `ALTER SCHEMA aseman RENAME TO `+AdminSchema); err != nil {
			return fmt.Errorf("renaming the old schema aseman to %s: %w", AdminSchema, err)
		}
	}
	rows, err := db.Query(ctx, `SELECT rolname FROM pg_roles WHERE rolname LIKE 'aseman\_%'`)
	if err != nil {
		return err
	}
	var old []string
	for rows.Next() {
		var r string
		if err := rows.Scan(&r); err != nil {
			rows.Close()
			return err
		}
		old = append(old, r)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return err
	}
	for _, r := range old {
		next := "buddy_" + strings.TrimPrefix(r, "aseman_")
		taken, err := exists(`SELECT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = $1)`, next)
		if err != nil {
			return err
		}
		if taken {
			fmt.Fprintf(os.Stderr, "dbsetup: both role %s and %s exist; leaving both\n", r, next)
			continue
		}
		if _, err := db.Exec(ctx, `ALTER ROLE `+pgx.Identifier{r}.Sanitize()+` RENAME TO `+pgx.Identifier{next}.Sanitize()); err != nil {
			return fmt.Errorf("renaming the old role %s to %s: %w", r, next, err)
		}
	}
	return nil
}

func ensureAdminSchema(ctx context.Context, db *pgx.Conn) error {
	if err := migrateLegacyNames(ctx, db); err != nil {
		return err
	}
	for _, q := range []string{
		`CREATE SCHEMA IF NOT EXISTS ` + AdminSchema,
		`CREATE TABLE IF NOT EXISTS ` + AdminSchema + `.kv (
			name       text        PRIMARY KEY,
			value      text        NOT NULL,
			created_at timestamptz NOT NULL DEFAULT now()
		)`,
	} {
		if _, err := db.Exec(ctx, q); err != nil {
			return fmt.Errorf("making the %s schema: %w", AdminSchema, err)
		}
	}
	return nil
}

var kvName = regexp.MustCompile(`^[a-z0-9_]{1,64}$`)

// KVGet returns a stored value; ok is false when there is none.
func KVGet(ctx context.Context, db *pgx.Conn, name string) (value string, ok bool, err error) {
	if !kvName.MatchString(name) {
		return "", false, fmt.Errorf("bad name %q", name)
	}
	if err := ensureAdminSchema(ctx, db); err != nil {
		return "", false, err
	}
	err = db.QueryRow(ctx, `SELECT value FROM `+AdminSchema+`.kv WHERE name = $1`, name).Scan(&value)
	if errors.Is(err, pgx.ErrNoRows) {
		return "", false, nil
	}
	return value, err == nil, err
}

// KVSet stores value unless a value is already there, and returns the one that
// ends up stored. Values are never overwritten: a secret that changed would log
// everyone out.
func KVSet(ctx context.Context, db *pgx.Conn, name, value string) (string, error) {
	if !kvName.MatchString(name) {
		return "", fmt.Errorf("bad name %q", name)
	}
	if err := ensureAdminSchema(ctx, db); err != nil {
		return "", err
	}
	if _, err := db.Exec(ctx, `INSERT INTO `+AdminSchema+`.kv (name, value) VALUES ($1, $2) ON CONFLICT (name) DO NOTHING`, name, value); err != nil {
		return "", err
	}
	var got string
	err := db.QueryRow(ctx, `SELECT value FROM `+AdminSchema+`.kv WHERE name = $1`, name).Scan(&got)
	return got, err
}

// RandomHex is 256 random bits as 64 hex characters.
func RandomHex() (string, error) {
	b := make([]byte, 32)
	if _, err := rand.Read(b); err != nil {
		return "", err
	}
	return hex.EncodeToString(b), nil
}

// KVRandom returns the stored value, making a random one first when there is none.
func KVRandom(ctx context.Context, db *pgx.Conn, name string) (string, error) {
	r, err := RandomHex()
	if err != nil {
		return "", err
	}
	return KVSet(ctx, db, name, r)
}

// ---------------------------------------------------------------------------
// Roles and schemas.

var serviceName = regexp.MustCompile(`^[a-z][a-z0-9_]{0,40}$`)

// Service is what one service needs to connect.
type Service struct {
	Role     string `json:"role"`
	User     string `json:"user"` // the login: Role, or Role.<ref> through Supabase's pooler
	Password string `json:"password"`
	Schema   string `json:"schema"`
	URI      string `json:"uri"`
}

// Result is what the entrypoint needs to configure everything.
type Result struct {
	Host     string `json:"host"`
	Port     string `json:"port"`
	Database string `json:"database"`
	SSLMode  string `json:"sslmode"`
	// UnsafeLocale: the database is not C-collated, so Synapse must be told it may run anyway.
	UnsafeLocale bool               `json:"unsafe_locale"`
	Collation    string             `json:"collation"`
	Services     map[string]Service `json:"services"`
}

// RoleFor is the PostgreSQL role of a service.
func RoleFor(name string) string { return "buddy_" + name }

// Setup makes (or updates) a role and a schema for each named service and checks
// that each can log in the way the services will, and lands in its own schema.
// It is safe to run on every start.
func Setup(ctx context.Context, c *Conn, names []string, logf func(format string, args ...any)) (*Result, error) {
	if logf == nil {
		logf = func(string, ...any) {}
	}
	for _, n := range names {
		if !serviceName.MatchString(n) {
			return nil, fmt.Errorf("bad service name %q", n)
		}
	}
	db, err := c.Dial(ctx)
	if err != nil {
		return nil, err
	}
	defer db.Close(ctx)
	if err := ensureAdminSchema(ctx, db); err != nil {
		return nil, err
	}
	res := &Result{Host: c.Host, Port: c.Port, Database: c.Database, SSLMode: c.SSLMode(), Services: map[string]Service{}}
	var ctype string
	if err := db.QueryRow(ctx, `SELECT datcollate, datctype FROM pg_database WHERE datname = current_database()`).Scan(&res.Collation, &ctype); err != nil {
		return nil, fmt.Errorf("reading the database's collation: %w", err)
	}
	res.UnsafeLocale = res.Collation != "C" || ctype != "C"

	for _, name := range names {
		role := RoleFor(name)
		pw, err := KVRandom(ctx, db, "dbpw_"+name)
		if err != nil {
			return nil, err
		}
		if !regexp.MustCompile(`^[0-9a-f]{64}$`).MatchString(pw) {
			return nil, fmt.Errorf("the stored password of %s is not what this version makes; refusing to build SQL from it", role)
		}
		qr, qs := pgx.Identifier{role}.Sanitize(), pgx.Identifier{name}.Sanitize()
		var exists bool
		if err := db.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = $1)`, role).Scan(&exists); err != nil {
			return nil, err
		}
		stmts := []string{}
		if exists {
			stmts = append(stmts, `ALTER ROLE `+qr+` WITH LOGIN PASSWORD '`+pw+`'`)
		} else {
			logf("creating role %s and schema %s", role, name)
			stmts = append(stmts, `CREATE ROLE `+qr+` WITH LOGIN PASSWORD '`+pw+`'`)
		}
		stmts = append(stmts,
			`CREATE SCHEMA IF NOT EXISTS `+qs,
			`GRANT ALL ON SCHEMA `+qs+` TO `+qr,
			`ALTER ROLE `+qr+` SET search_path = `+qs,
		)
		for _, s := range stmts {
			if _, err := db.Exec(ctx, s); err != nil {
				return nil, fmt.Errorf("setting up %s (%s): %w", role, firstWord(s), err)
			}
		}
		login := c.LoginFor(role)
		res.Services[name] = Service{Role: role, User: login, Password: pw, Schema: name, URI: c.URI(login, pw)}
	}

	// Prove it the way the services will use it: their own login, through the same address.
	for _, name := range names {
		if err := verify(ctx, c, res.Services[name]); err != nil {
			return nil, err
		}
	}
	return res, nil
}

func firstWord(s string) string {
	f := strings.Fields(s)
	if len(f) >= 2 {
		return f[0] + " " + f[1]
	}
	return s
}

func verify(ctx context.Context, c *Conn, s Service) error {
	ctx, cancel := context.WithTimeout(ctx, 30*time.Second)
	defer cancel()
	conn, err := pgx.Connect(ctx, s.URI)
	if err != nil {
		return fmt.Errorf("the new role %s cannot log in: %w", s.User, c.explainLogin(err, s))
	}
	defer conn.Close(ctx)
	var schema string
	if err := conn.QueryRow(ctx, `SELECT current_schema()`).Scan(&schema); err != nil {
		return err
	}
	if schema != s.Schema {
		return fmt.Errorf("%s connects with schema %q instead of %q: the connection path does not apply a role's search_path, "+
			"and Synapse and the bridges would write to the wrong place. Use the session pooler (port 5432) or a direct connection", s.User, schema, s.Schema)
	}
	return nil
}

func (c *Conn) explainLogin(err error, s Service) error {
	msg := strings.ReplaceAll(err.Error(), s.Password, "***")
	if strings.Contains(msg, "Tenant or user not found") {
		return fmt.Errorf("%s (the pooler did not accept %q as a user: is %q a Supabase project's pooler?)", msg, s.User, c.Host)
	}
	return errors.New(msg)
}
