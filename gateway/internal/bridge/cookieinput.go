package bridge

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"regexp"
	"sort"
	"strings"

	"go.mau.fi/util/curl"
)

// InputError is a problem with what a person pasted, in words they can act on.
type InputError struct{ Message string }

func (e *InputError) Error() string { return e.Message }

func inputErr(format string, a ...any) error { return &InputError{Message: fmt.Sprintf(format, a...)} }

// CookieInput turns what a person pasted for a cookies step into the values the
// bridge asks for, keyed by field id. It reads what mautrix's own login command
// reads (a cURL command copied from the browser's network tab, or a JSON object
// keyed by field id), plus a bare "Cookie:" header or name=value; pairs.
//
// It is the same rule mautrix uses, so a value that works for a bridge's own
// command works here.
func CookieInput(fields []CookieField, pasted string) (map[string]string, error) {
	pasted = strings.TrimSpace(strings.TrimPrefix(pasted, string(rune(0xFEFF))))
	if pasted == "" {
		return nil, inputErr("Paste the cURL command, or the JSON object with the values, first.")
	}
	got := map[string]string{}
	switch {
	case strings.HasPrefix(pasted, "curl"):
		if err := fromCurl(fields, pasted, got); err != nil {
			return nil, err
		}
	case strings.HasPrefix(pasted, "{"):
		var raw map[string]any
		if err := json.Unmarshal([]byte(pasted), &raw); err != nil {
			return nil, inputErr("That is not valid JSON (%v). Paste an object like {\"name\": \"value\"}.", err)
		}
		for k, v := range raw {
			switch t := v.(type) {
			case string:
				got[k] = t
			case float64, bool:
				got[k] = fmt.Sprint(t)
			}
		}
	default:
		// "SID=...; HSID=..." as one line, or one pair per line.
		header := strings.Join(strings.Fields(strings.NewReplacer("\n", " ", "\r", " ").Replace(strings.TrimPrefix(pasted, "Cookie:"))), " ")
		req := &http.Request{Header: http.Header{"Cookie": {header}}}
		for _, c := range req.Cookies() {
			if c.Name != "" && strings.Contains(header, c.Name+"=") {
				got[c.Name] = c.Value
			}
		}
		if len(got) == 0 {
			return nil, inputErr("That is not a cURL command, a JSON object or a list of name=value cookies.")
		}
	}
	// A cookie's value is URL-encoded in a header and not in JSON: decode it the way the bridge's own command does.
	for _, f := range fields {
		if v, ok := got[f.ID]; ok && hasSource(f, "cookie") {
			if dec, err := url.PathUnescape(v); err == nil {
				got[f.ID] = dec
			}
		}
	}
	var missing []string
	for _, f := range fields {
		v, ok := got[f.ID]
		if !ok || v == "" {
			if f.Required {
				missing = append(missing, f.ID)
			}
			delete(got, f.ID)
			continue
		}
		if f.Pattern != "" {
			if re, err := regexp.Compile(f.Pattern); err == nil && !re.MatchString(v) {
				return nil, inputErr("The value for %s does not look right (it must match %s).", f.ID, f.Pattern)
			}
		}
	}
	if len(missing) > 0 {
		sort.Strings(missing)
		return nil, inputErr("Some values are missing: %s.", strings.Join(missing, ", "))
	}
	// Only what the bridge asked for goes on.
	known := map[string]bool{}
	for _, f := range fields {
		known[f.ID] = true
	}
	for k := range got {
		if !known[k] {
			delete(got, k)
		}
	}
	return got, nil
}

func hasSource(f CookieField, kind string) bool {
	for _, s := range f.Sources {
		if s.Type == kind {
			return true
		}
	}
	return false
}

func fromCurl(fields []CookieField, cmd string, got map[string]string) error {
	parsed, err := curl.Parse(cmd)
	if err != nil {
		return inputErr("That cURL command could not be read: %v", err)
	}
	if parsed.URL == nil {
		return inputErr("That cURL command could not be read: it has no https:// address. Copy the whole command.")
	}
	cookies := map[string]string{}
	for _, c := range parsed.Cookies() {
		v, err := url.PathUnescape(c.Value)
		if err != nil {
			return inputErr("The cookie %s could not be read: %v", c.Name, err)
		}
		cookies[c.Name] = v
	}
	var missing, unsupported []string
	for _, f := range fields {
		var value string
		var supported bool
		for _, src := range f.Sources {
			switch src.Type {
			case "cookie":
				supported = true
				value = cookies[src.Name]
			case "request_header":
				supported = true
				value = parsed.Header.Get(src.Name)
			case "request_body":
				supported = true
				switch {
				case parsed.MultipartForm != nil:
					if vs := parsed.MultipartForm.Value[src.Name]; len(vs) > 0 {
						value = vs[0]
					}
				case parsed.ParsedJSON != nil:
					if v, ok := parsed.ParsedJSON[src.Name]; ok {
						value = fmt.Sprint(v)
					}
				}
			}
			if value != "" {
				got[f.ID] = value
				break
			}
		}
		if value == "" && f.Required {
			if supported {
				missing = append(missing, f.ID)
			} else {
				unsupported = append(unsupported, f.ID)
			}
		}
	}
	if len(unsupported) > 0 {
		return inputErr("These values cannot be taken from a cURL command: %s. Paste a JSON object with them instead.", strings.Join(unsupported, ", "))
	}
	if len(missing) > 0 {
		return inputErr("The cURL command does not contain: %s. Copy the request again from a window you are signed in on.", strings.Join(missing, ", "))
	}
	return nil
}
