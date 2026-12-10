package config

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func env(m map[string]string) Getenv { return func(k string) string { return m[k] } }

func good() map[string]string {
	return map[string]string{
		"ASEMAN_SERVER_NAME":          "aseman.test",
		"ASEMAN_AS_TOKEN":             strings.Repeat("a", 32),
		"ASEMAN_GATEWAY_DATABASE_URL": "postgres://aseman_gateway:x@127.0.0.1:5432/postgres",
	}
}

func TestLoadAppliesDefaults(t *testing.T) {
	c, err := Load(env(good()))
	if err != nil {
		t.Fatal(err)
	}
	if c.Addr != "127.0.0.1:8480" || c.MatrixURL != "http://127.0.0.1:8008" || c.DecillionURL != "https://preview.decillionai.com" || c.SessionTTL != 30*time.Minute {
		t.Fatalf("defaults: %+v", c)
	}
}

func TestLoadReportsEveryProblemAtOnce(t *testing.T) {
	_, err := Load(env(map[string]string{"DECILLION_API_URL": "ftp://x", "ASEMAN_SESSION_SECRET": "short", "ASEMAN_SESSION_TTL": "5s"}))
	if err == nil {
		t.Fatal("want an error")
	}
	for _, want := range []string{"ASEMAN_SESSION_TTL"} {
		if !strings.Contains(err.Error(), want) {
			t.Fatalf("missing %q in %v", want, err)
		}
	}
	m := good()
	m["DECILLION_API_URL"] = "ftp://x"
	m["ASEMAN_SESSION_SECRET"] = "short"
	delete(m, "ASEMAN_AS_TOKEN")
	delete(m, "ASEMAN_GATEWAY_DATABASE_URL")
	_, err = Load(env(m))
	for _, want := range []string{"ASEMAN_AS_TOKEN", "DECILLION_API_URL", "ASEMAN_SESSION_SECRET", "ASEMAN_GATEWAY_DATABASE_URL"} {
		if err == nil || !strings.Contains(err.Error(), want) {
			t.Fatalf("missing %q in %v", want, err)
		}
	}
}

func TestAllowedAccountsAreNormalised(t *testing.T) {
	m := good()
	m["ASEMAN_ALLOWED_ACCOUNTS"] = " AAAA ,bbbb,, "
	c, err := Load(env(m))
	if err != nil || !c.AllowedAccounts["aaaa"] || !c.AllowedAccounts["bbbb"] || len(c.AllowedAccounts) != 2 {
		t.Fatalf("%+v %v", c, err)
	}
}

func TestEnsureSessionSecretPersistsAcrossRestarts(t *testing.T) {
	dir := t.TempDir()
	m := good()
	m["ASEMAN_DATA_DIR"] = dir
	a, _ := Load(env(m))
	if err := a.EnsureSessionSecret(); err != nil || len(a.SessionSecret) < 32 {
		t.Fatalf("%v %d", err, len(a.SessionSecret))
	}
	b, _ := Load(env(m))
	if err := b.EnsureSessionSecret(); err != nil || string(a.SessionSecret) != string(b.SessionSecret) {
		t.Fatal("the secret must survive a restart")
	}
	if fi, err := os.Stat(filepath.Join(dir, "session.secret")); err != nil || fi.Mode().Perm() != 0o600 {
		t.Fatalf("secret file must be 0600: %v %v", fi, err)
	}
}

func TestBalePaymentsAreOffUnlessConfigured(t *testing.T) {
	c, err := Load(env(good()))
	if err != nil || c.BalePay != nil {
		t.Fatalf("%+v %v", c, err)
	}
}

func TestBalePaymentsAreReadFromTheEnvironment(t *testing.T) {
	m := good()
	m["ASEMAN_BALE_PAY_TOKEN"] = "WALLET-x"
	m["ASEMAN_BALE_BOT_TOKEN"] = "111:bot"
	m["ASEMAN_BALE_DECILLION_API_KEY"] = "dk_live_x"
	m["ASEMAN_BALE_GIFT_CARD_CODES"] = "GC-AAA"
	m["ASEMAN_BALE_TOMAN_PER_CREDIT"] = "1500"
	c, err := Load(env(m))
	if err != nil || c.BalePay == nil || c.BalePay.TomanPerCredit != 1500 || c.BalePay.PayToken != "WALLET-x" {
		t.Fatalf("%+v %v", c, err)
	}
}

func TestAHalfConfiguredBalePaymentStopsTheGatewayAtStart(t *testing.T) {
	m := good()
	m["ASEMAN_BALE_PAY_TOKEN"] = "WALLET-x" // the payment token alone cannot call Bale
	_, err := Load(env(m))
	if err == nil {
		t.Fatal("a partial payment setup must not start silently")
	}
	for _, want := range []string{"ASEMAN_BALE_BOT_TOKEN", "ASEMAN_BALE_GIFT_CARD_CODES", "ASEMAN_BALE_TOMAN_PER_CREDIT"} {
		if !strings.Contains(err.Error(), want) {
			t.Errorf("missing %s in %v", want, err)
		}
	}
}
