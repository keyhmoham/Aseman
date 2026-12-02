package matrix

import (
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// opaque hides what a reader is, as the readers the gateway really uploads do (a client's request
// body, a limited reader): Go cannot measure it, so a request made from it carries no length unless
// one is set.
type opaque struct{ io.Reader }

// Synapse answers an upload with no Content-Length with 400 ("Request must specify a
// Content-Length"). An upload through the gateway failed that way for every network, and its
// integration test passed because it uploaded a bytes.Reader, whose length Go knows.
func TestAnUploadStatesItsLength(t *testing.T) {
	var gotLen int64 = -2
	var chunked bool
	var got string
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gotLen, chunked = r.ContentLength, len(r.TransferEncoding) > 0
		b, _ := io.ReadAll(r.Body)
		got = string(b)
		if r.ContentLength < 0 {
			w.WriteHeader(http.StatusBadRequest)
			_, _ = w.Write([]byte(`{"errcode":"M_MISSING_PARAM","error":"Request must specify a Content-Length"}`))
			return
		}
		_, _ = w.Write([]byte(`{"content_uri":"mxc://s.test/abc"}`))
	}))
	defer srv.Close()

	const payload = "a photo"
	mxc, err := New(srv.URL, "tok").As("@u:s.test").Upload(t.Context(), "image/jpeg", "a.jpg", int64(len(payload)), opaque{strings.NewReader(payload)})
	if err != nil || mxc != "mxc://s.test/abc" {
		t.Fatalf("%q %v", mxc, err)
	}
	if gotLen != int64(len(payload)) || chunked || got != payload {
		t.Fatalf("length %d, chunked %v, body %q", gotLen, chunked, got)
	}
	if _, err := New(srv.URL, "tok").As("@u:s.test").Upload(t.Context(), "image/jpeg", "a.jpg", 0, strings.NewReader("")); err == nil {
		t.Fatal("an upload with no length was sent")
	}
}
