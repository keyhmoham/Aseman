package unified

import (
	"encoding/json"
	"strings"
)

// nativePrefixes are the namespaces a bridge uses for what Matrix has no field for.
var nativePrefixes = []string{"fi.mau.", "com.beeper.", "org.matrix.msc"}

// nativeSkip are keys with those prefixes that carry nothing a client needs beyond
// what the gateway already reads, or that are plumbing.
var nativeSkip = map[string]bool{
	"org.matrix.msc1767.message":       true, // the body again, as an extensible event
	"org.matrix.msc1767.text":          true,
	"org.matrix.msc1767.html":          true,
	"org.matrix.msc3245.voice":         true, // read as Media.Voice
	"fi.mau.double_puppet_source":      true,
	"com.beeper.exclude_from_timeline": true,
	// mautrix-gmessages attaches each message's raw protobuf (base64, up to 8 KB) for debugging.
	"fi.mau.gmessages.raw_debug_data": true,
}

// nativeExact are extension keys that do not use a namespace above.
var nativeExact = map[string]bool{
	"page.codeberg.everypizza.msc4193.spoiler": true,
	// The address of the post or story a Facebook or Instagram message shares (mautrix-meta sets it
	// on the message beside the preview it makes). A plugin may open it; the app checks the scheme.
	"external_url": true,
}

const (
	maxNativeValue = 16 << 10
	maxNativeTotal = 64 << 10
)

// nativeOf picks the extension keys of an event's content.
func nativeOf(content map[string]json.RawMessage) map[string]json.RawMessage {
	var out map[string]json.RawMessage
	total := 0
	for k, v := range content {
		if nativeSkip[k] || !(hasNativePrefix(k) || nativeExact[k]) {
			continue
		}
		if len(v) > maxNativeValue || total+len(v) > maxNativeTotal {
			continue
		}
		total += len(v)
		if out == nil {
			out = map[string]json.RawMessage{}
		}
		if k == "com.beeper.linkpreviews" {
			v = previewsOf(v)
		}
		out[k] = v
	}
	// Bridges also flag a media message inside its info object (a Telegram spoiler,
	// a round video): those keys are passed on under "info".
	if len(content["info"]) > 0 {
		var info map[string]json.RawMessage
		if json.Unmarshal(content["info"], &info) == nil {
			picked := map[string]json.RawMessage{}
			for k, v := range info {
				if (hasNativePrefix(k) || nativeExact[k]) && len(v) <= maxNativeValue {
					picked[k] = v
				}
			}
			if len(picked) > 0 {
				if raw, err := json.Marshal(picked); err == nil {
					if out == nil {
						out = map[string]json.RawMessage{}
					}
					out["info"] = raw
				}
			}
		}
	}
	return out
}

// previewsOf makes a message's link previews safe to hand a client: an image is an
// mxc:// address, which a client cannot open, so it becomes a gateway media path.
func previewsOf(raw json.RawMessage) json.RawMessage {
	var list []map[string]any
	if json.Unmarshal(raw, &list) != nil {
		return raw
	}
	for _, p := range list {
		for _, key := range []string{"og:image", "beeper:image:encryption"} {
			if key != "og:image" {
				delete(p, key) // encryption keys never leave the server
				continue
			}
			if u, ok := p[key].(string); ok && strings.HasPrefix(u, "mxc://") {
				p[key] = "media/" + MediaToken(u)
			} else {
				delete(p, key) // not something the client may fetch from anywhere else
			}
		}
	}
	out, err := json.Marshal(list)
	if err != nil {
		return raw
	}
	return out
}

func hasNativePrefix(k string) bool {
	for _, p := range nativePrefixes {
		if strings.HasPrefix(k, p) {
			return true
		}
	}
	return false
}
