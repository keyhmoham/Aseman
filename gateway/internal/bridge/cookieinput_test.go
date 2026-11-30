package bridge

import (
	"encoding/json"
	"os"
	"strings"
	"testing"
)

// The fields are the ones the real mautrix-gmessages bridge asked for (golden).
func gmessagesFields(t *testing.T) []CookieField {
	t.Helper()
	raw, err := os.ReadFile("testdata/golden/gmessages/start.google.json")
	if err != nil {
		t.Fatal(err)
	}
	var r rawStep
	if err := json.Unmarshal(raw, &r); err != nil {
		t.Fatal(err)
	}
	return stepOf(&r).Cookies.Fields
}

func TestCookieInputFromACurlCommand(t *testing.T) {
	f := gmessagesFields(t)
	cmd := "curl 'https://messages.google.com/web/config' -H 'accept: */*' -H 'cookie: SID=s1; HSID=h1; SSID=s2; OSID=o1; APISID=a1; SAPISID=sa%2F1; __Secure-1PSIDTS=ts' --compressed"
	got, err := CookieInput(f, cmd)
	if err != nil {
		t.Fatal(err)
	}
	if got["SID"] != "s1" || got["SAPISID"] != "sa/1" || got["__Secure-1PSIDTS"] != "ts" || len(got) != 7 {
		t.Fatalf("%v", got)
	}
}

func TestCookieInputFromJSONAndFromACookieHeader(t *testing.T) {
	f := gmessagesFields(t)
	j := `{"SID":"s","HSID":"h","SSID":"s2","OSID":"o","APISID":"a","SAPISID":"sa","other":"x"}`
	got, err := CookieInput(f, j)
	if err != nil || got["OSID"] != "o" || got["other"] != "" {
		t.Fatalf("%v %v", got, err)
	}
	h := "Cookie: SID=s; HSID=h; SSID=s2;\nOSID=o; APISID=a; SAPISID=sa"
	got, err = CookieInput(f, h)
	if err != nil || got["SAPISID"] != "sa" || len(got) != 6 {
		t.Fatalf("%v %v", got, err)
	}
}

func TestCookieInputSaysWhatIsWrong(t *testing.T) {
	f := gmessagesFields(t)
	for _, tc := range []struct{ in, want string }{
		{"", "Paste"},
		{"hello", "not a cURL"},
		{`{"SID": `, "not valid JSON"},
		{`{"SID":"s"}`, "missing: APISID, HSID, OSID, SAPISID, SSID"},
		{"curl 'https://x.test' -H 'cookie: SID=s'", "does not contain"},
		{"curl", "could not be read"},
	} {
		_, err := CookieInput(f, tc.in)
		ie, ok := err.(*InputError)
		if !ok || !strings.Contains(ie.Message, tc.want) {
			t.Errorf("%q: got %v, want it to mention %q", tc.in, err, tc.want)
		}
	}
}

func TestCookieInputChecksAPattern(t *testing.T) {
	f := []CookieField{{ID: "token", Required: true, Pattern: `^xoxc-`, Sources: []CookieSource{{Type: "local_storage", Name: "token"}}}}
	if _, err := CookieInput(f, `{"token":"nope"}`); err == nil || !strings.Contains(err.Error(), "does not look right") {
		t.Fatalf("%v", err)
	}
	if got, err := CookieInput(f, `{"token":"xoxc-1"}`); err != nil || got["token"] != "xoxc-1" {
		t.Fatalf("%v %v", got, err)
	}
	// A value that only a browser can read cannot come from a cURL command, and the person is told so.
	if _, err := CookieInput(f, "curl 'https://x.test' -H 'cookie: a=b'"); err == nil || !strings.Contains(err.Error(), "cannot be taken from a cURL") {
		t.Fatalf("%v", err)
	}
}
