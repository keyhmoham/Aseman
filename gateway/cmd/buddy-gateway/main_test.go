package main

import (
	"bytes"
	"encoding/json"
	"testing"
)

func TestPlatformsOutputIsTheTableTheImageBuildReads(t *testing.T) {
	var buf bytes.Buffer
	if err := printPlatforms(&buf); err != nil {
		t.Fatal(err)
	}
	var rows []map[string]any
	if err := json.Unmarshal(buf.Bytes(), &rows); err != nil {
		t.Fatalf("%v\n%s", err, buf.String())
	}
	by := map[string]map[string]any{}
	for _, r := range rows {
		by[r["id"].(string)] = r
	}
	if _, ok := by["imessage"]; ok {
		t.Fatal("a platform the container cannot run must not be offered to the build")
	}
	for _, id := range []string{"telegram", "whatsapp", "signal", "facebook", "instagram", "discord"} {
		r := by[id]
		if r == nil || r["repo"] == "" || r["ref"] == "" || r["bin"] == "" || r["port"].(float64) == 0 {
			t.Errorf("%s: %v", id, r)
		}
	}
	// Facebook and Instagram come from one repository as two binaries.
	if by["facebook"]["repo"] != by["instagram"]["repo"] || by["facebook"]["bin"] == by["instagram"]["bin"] {
		t.Fatalf("%v %v", by["facebook"], by["instagram"])
	}
	if by["discord"]["bin"] != "mautrix-discord" || by["discord"]["cmd"] != "" || by["discord"]["protocol"] != "discord-legacy" {
		t.Fatalf("legacy discord is built from the repository root: %v", by["discord"])
	}
	if req := by["telegram"]["requires"].([]any); len(req) != 2 {
		t.Fatalf("%v", req)
	}
	if req := by["whatsapp"]["requires"].([]any); len(req) != 0 {
		t.Fatalf("an empty list, not null: %v", req)
	}
}
