package config

import (
	"os"
	"strings"
)

// ImportLegacyEnv lets a deployment that still sets the pre-rename ASEMAN_*
// variables keep working: each ASEMAN_X is copied to BUDDY_X unless BUDDY_X is
// already set. It returns the names it copied, so the caller can say so.
func ImportLegacyEnv() []string {
	return importLegacyEnv(os.Environ(), os.LookupEnv, os.Setenv)
}

func importLegacyEnv(environ []string, lookup func(string) (string, bool), set func(k, v string) error) []string {
	var copied []string
	for _, kv := range environ {
		k, v, ok := strings.Cut(kv, "=")
		if !ok || !strings.HasPrefix(k, "ASEMAN_") || strings.TrimSpace(v) == "" {
			continue
		}
		next := "BUDDY_" + strings.TrimPrefix(k, "ASEMAN_")
		if cur, set0 := lookup(next); set0 && strings.TrimSpace(cur) != "" {
			continue
		}
		if set(next, v) == nil {
			copied = append(copied, k)
		}
	}
	return copied
}
