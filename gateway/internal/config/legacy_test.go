package config

import (
	"reflect"
	"testing"
)

func TestImportLegacyEnv(t *testing.T) {
	env := map[string]string{"BUDDY_SERVER_NAME": "new.example", "BUDDY_EMPTY": " "}
	lookup := func(k string) (string, bool) { v, ok := env[k]; return v, ok }
	set := func(k, v string) error { env[k] = v; return nil }
	copied := importLegacyEnv([]string{
		"ASEMAN_BALE_BOT_TOKEN=123:abc",  // copied
		"ASEMAN_SERVER_NAME=old.example", // BUDDY_ already set: kept
		"ASEMAN_EMPTY=value",             // BUDDY_ is blank: replaced
		"ASEMAN_BLANK= ",                 // nothing to copy
		"OTHER=x",
	}, lookup, set)
	if want := []string{"ASEMAN_BALE_BOT_TOKEN", "ASEMAN_EMPTY"}; !reflect.DeepEqual(copied, want) {
		t.Fatalf("copied %v, want %v", copied, want)
	}
	if env["BUDDY_BALE_BOT_TOKEN"] != "123:abc" || env["BUDDY_SERVER_NAME"] != "new.example" || env["BUDDY_EMPTY"] != "value" {
		t.Fatalf("env = %v", env)
	}
	if _, ok := env["BUDDY_BLANK"]; ok {
		t.Fatal("a blank legacy value must not be copied")
	}
}
