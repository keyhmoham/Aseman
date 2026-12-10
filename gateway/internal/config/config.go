// Package config reads the gateway's settings from the environment.
//
// The container's entrypoint generates the secrets and the bridge list and
// exports them; nothing here is ever sent to a client.
package config

import (
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/balepay"
)

// Config is everything the gateway needs to run.
type Config struct {
	// Addr is where the gateway listens (loopback: nginx is the only caller).
	Addr string
	// MatrixURL is Synapse's client-server API, reachable from the container only.
	MatrixURL string
	// ServerName is Synapse's server_name: the domain of every MXID.
	ServerName string
	// ASToken is the gateway appservice's token (its registration's as_token).
	ASToken string
	// DecillionURL is the node every person signs in to.
	DecillionURL string
	// SessionSecret signs gateway sessions.
	SessionSecret []byte
	// SessionTTL is how long a gateway session lasts before the client proves
	// its Decillion identity again.
	SessionTTL time.Duration
	// DatabaseURL is the gateway's own PostgreSQL login (its role and schema),
	// made by the container's entrypoint.
	DatabaseURL string
	// DataDir holds only what the gateway keeps on disk: the session secret
	// when none was configured, and an old state.json to import once.
	DataDir string
	// BridgesFile lists the bridges the container runs (see bridge.LoadFile).
	BridgesFile string
	// AllowedAccounts, when set, restricts the gateway to those Decillion
	// accounts (comma-separated ids). Empty: every person the node signs in.
	AllowedAccounts map[string]bool
	// BalePay is the Bale bot payment service's settings; nil when no ASEMAN_BALE_*
	// secret is set (credits cannot be bought through Bale).
	BalePay *balepay.Config
}

// Getenv is os.Getenv, replaceable in tests.
type Getenv func(string) string

// Load reads the configuration. It returns every problem at once.
func Load(get Getenv) (*Config, error) {
	if get == nil {
		get = os.Getenv
	}
	def := func(key, fallback string) string {
		if v := strings.TrimSpace(get(key)); v != "" {
			return v
		}
		return fallback
	}
	c := &Config{
		Addr:         def("ASEMAN_GATEWAY_ADDR", "127.0.0.1:8480"),
		MatrixURL:    strings.TrimRight(def("ASEMAN_MATRIX_URL", "http://127.0.0.1:8008"), "/"),
		ServerName:   def("ASEMAN_SERVER_NAME", ""),
		ASToken:      def("ASEMAN_AS_TOKEN", ""),
		DecillionURL: strings.TrimRight(def("DECILLION_API_URL", "https://preview.decillionai.com"), "/"),
		DatabaseURL:  def("ASEMAN_GATEWAY_DATABASE_URL", ""),
		DataDir:      def("ASEMAN_DATA_DIR", "/data/gateway"),
		SessionTTL:   30 * time.Minute,
	}
	c.BridgesFile = def("ASEMAN_BRIDGES_FILE", filepath.Join(filepath.Dir(c.DataDir), "bridges", "bridges.json"))
	if v := get("ASEMAN_SESSION_TTL"); strings.TrimSpace(v) != "" {
		d, err := time.ParseDuration(strings.TrimSpace(v))
		if err != nil || d < time.Minute {
			return nil, fmt.Errorf("ASEMAN_SESSION_TTL must be a duration of at least 1m, got %q", v)
		}
		c.SessionTTL = d
	}
	if raw := strings.TrimSpace(get("ASEMAN_ALLOWED_ACCOUNTS")); raw != "" {
		c.AllowedAccounts = map[string]bool{}
		for _, id := range strings.Split(raw, ",") {
			if id = strings.ToLower(strings.TrimSpace(id)); id != "" {
				c.AllowedAccounts[id] = true
			}
		}
	}

	var problems []error
	if c.ServerName == "" {
		problems = append(problems, errors.New("ASEMAN_SERVER_NAME is required"))
	}
	if c.DatabaseURL == "" {
		problems = append(problems, errors.New("ASEMAN_GATEWAY_DATABASE_URL is required (the container's entrypoint makes it)"))
	}
	if len(c.ASToken) < 32 {
		problems = append(problems, errors.New("ASEMAN_AS_TOKEN is required and must be at least 32 characters"))
	}
	if !strings.HasPrefix(c.DecillionURL, "http://") && !strings.HasPrefix(c.DecillionURL, "https://") {
		problems = append(problems, fmt.Errorf("DECILLION_API_URL must be an http(s) URL, got %q", c.DecillionURL))
	}
	if s := strings.TrimSpace(get("ASEMAN_SESSION_SECRET")); s != "" {
		if len(s) < 32 {
			problems = append(problems, errors.New("ASEMAN_SESSION_SECRET must be at least 32 characters"))
		}
		c.SessionSecret = []byte(s)
	}
	pay, payProblems := balepay.LoadConfig(balepay.Getenv(get))
	problems = append(problems, payProblems...)
	c.BalePay = pay
	if len(problems) > 0 {
		return nil, errors.Join(problems...)
	}
	return c, nil
}

// EnsureSessionSecret generates and persists a session secret when none was
// configured, so sessions survive a restart without anyone choosing a secret.
func (c *Config) EnsureSessionSecret() error {
	if len(c.SessionSecret) > 0 {
		return nil
	}
	if err := os.MkdirAll(c.DataDir, 0o700); err != nil {
		return err
	}
	path := filepath.Join(c.DataDir, "session.secret")
	if b, err := os.ReadFile(path); err == nil && len(strings.TrimSpace(string(b))) >= 32 {
		c.SessionSecret = []byte(strings.TrimSpace(string(b)))
		return nil
	}
	raw := make([]byte, 32)
	if _, err := rand.Read(raw); err != nil {
		return err
	}
	secret := hex.EncodeToString(raw)
	if err := os.WriteFile(path, []byte(secret+"\n"), 0o600); err != nil {
		return err
	}
	c.SessionSecret = []byte(secret)
	return nil
}
