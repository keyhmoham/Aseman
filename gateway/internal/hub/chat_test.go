package hub

import (
	"encoding/json"
	"testing"

	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

func capsWithFeatures(t *testing.T, features string) unified.Caps {
	t.Helper()
	info := unified.NewRoomInfo("!r:s.test")
	key := ""
	info.ApplyState([]matrix.Event{{Type: "com.beeper.room_features", StateKey: &key, Content: json.RawMessage(features)}})
	return capsOf(info)
}

// WhatsApp takes 2000 MiB a file. The gateway takes 64: a chat tells the client the smaller, so
// the client refuses a bigger file itself, in words, instead of sending it to be refused.
func TestAChatStatesTheLargestFileThatCanBeSent(t *testing.T) {
	big := capsWithFeatures(t, `{"file":{"m.file":{"mime_types":{"*/*":2},"max_size":2097152000}}}`)
	if big.MaxFileBytes != MaxUpload {
		t.Fatalf("a bridge's own limit above the gateway's: %d", big.MaxFileBytes)
	}
	unstated := capsWithFeatures(t, `{"file":{"m.file":{"mime_types":{"*/*":2}}}}`)
	if unstated.MaxFileBytes != MaxUpload {
		t.Fatalf("no limit stated: %d", unstated.MaxFileBytes)
	}
	small := capsWithFeatures(t, `{"file":{"m.file":{"mime_types":{"*/*":2},"max_size":1000}}}`)
	if small.MaxFileBytes != 1000 {
		t.Fatalf("a bridge's own smaller limit stays: %d", small.MaxFileBytes)
	}
	none := capsWithFeatures(t, `{"reply":2}`)
	if none.Files || none.MaxFileBytes != 0 {
		t.Fatalf("a chat that takes no files has no limit to state: %+v", none)
	}
}
