// Package bridge talks to the mautrix bridges' provisioning APIs and presents
// every one of them, whatever protocol it speaks, through one interface.
//
// The provisioning API is where a person logs in to a remote network and asks
// a bridge for contacts or a new chat. It is authenticated with the bridge's
// shared secret plus the Matrix user the call is for, so only the gateway
// (which holds the secret) can call it; the secret never reaches a client.
package bridge

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
)

// Error is an error answer of a bridge, passed on faithfully: its code
// ("FI.MAU.TELEGRAM.PHONE_NUMBER_NOT_PROVIDED") is what tells a person why.
type Error struct {
	Status  int    `json:"-"`
	Code    string `json:"errcode"`
	Message string `json:"error"`
}

func (e *Error) Error() string { return fmt.Sprintf("bridge %d %s: %s", e.Status, e.Code, e.Message) }

// ErrUnsupported means the bridge does not offer the operation.
var ErrUnsupported = errors.New("the bridge does not support this")

// Text is a user-facing string. Released bridges send a plain string; newer
// ones send {"text": "...", "key": "..."}. Both are accepted; the text is kept.
type Text string

// UnmarshalJSON accepts a string, an object with a text field, or null.
func (t *Text) UnmarshalJSON(b []byte) error {
	if string(b) == "null" {
		*t = ""
		return nil
	}
	var s string
	if json.Unmarshal(b, &s) == nil {
		*t = Text(s)
		return nil
	}
	var o struct {
		Text string `json:"text"`
	}
	if err := json.Unmarshal(b, &o); err != nil {
		return err
	}
	*t = Text(o.Text)
	return nil
}

// Flow is one way of logging in to a network.
type Flow struct {
	ID          string `json:"id"`
	Name        Text   `json:"name"`
	Description Text   `json:"description"`
}

// Option is one choice of a select field. bridgev2 sends a select's options as
// plain strings; the gateway offers every client {id, name}, so a string is both.
type Option struct {
	ID   string `json:"id"`
	Name Text   `json:"name"`
}

// UnmarshalJSON accepts the three shapes bridges send: a plain string, {id, name}
// (older) and {value, label} where label is a string or {text} (newer).
func (o *Option) UnmarshalJSON(b []byte) error {
	var s string
	if json.Unmarshal(b, &s) == nil {
		*o = Option{ID: s, Name: Text(s)}
		return nil
	}
	var v struct {
		ID    string `json:"id"`
		Name  Text   `json:"name"`
		Value string `json:"value"`
		Label Text   `json:"label"`
	}
	if err := json.Unmarshal(b, &v); err != nil {
		return err
	}
	o.ID, o.Name = v.ID, v.Name
	if o.ID == "" {
		o.ID = v.Value
	}
	if o.Name == "" {
		o.Name = v.Label
	}
	if o.Name == "" {
		o.Name = Text(o.ID)
	}
	return nil
}

// Field is something a person is asked to fill in.
type Field struct {
	ID          string   `json:"id"`
	Type        string   `json:"type"`
	Name        Text     `json:"name"`
	Description Text     `json:"description,omitempty"`
	Default     string   `json:"default,omitempty"`
	Placeholder Text     `json:"placeholder,omitempty"`
	Optional    bool     `json:"optional,omitempty"`
	Pattern     string   `json:"pattern,omitempty"`
	MinLength   int      `json:"min_length,omitempty"`
	MaxLength   int      `json:"max_length,omitempty"`
	Options     []Option `json:"options,omitempty"`
}

// UnmarshalJSON reads a bridge's field: it calls the default "default_value".
func (f *Field) UnmarshalJSON(b []byte) error {
	type plain Field
	aux := struct {
		*plain
		DefaultValue string `json:"default_value"`
	}{plain: (*plain)(f)}
	if err := json.Unmarshal(b, &aux); err != nil {
		return err
	}
	if aux.DefaultValue != "" {
		f.Default = aux.DefaultValue
	}
	return nil
}

// Display is something shown while the bridge waits (a QR code to scan, an
// emoji or a code to compare).
type Display struct {
	Kind      string `json:"kind"` // qr, emoji, code, nothing
	Data      string `json:"data,omitempty"`
	ImageURL  string `json:"image_url,omitempty"`
	CanCancel bool   `json:"can_cancel,omitempty"`
}

// CookieSource is one way to get a value: a cookie, a local-storage key, a
// request header or body field, or something a client implements specially.
type CookieSource struct {
	Type            string `json:"type"` // cookie, local_storage, request_header, request_body, special
	Name            string `json:"name"`
	RequestURLRegex string `json:"request_url_regex,omitempty"`
	CookieDomain    string `json:"cookie_domain,omitempty"`
}

// CookieField is one value the bridge needs. Its ID is the key it is submitted under.
type CookieField struct {
	ID       string         `json:"id"`
	Required bool           `json:"required"`
	Sources  []CookieSource `json:"sources"`
	Pattern  string         `json:"pattern,omitempty"`
}

// InitialCookie is one to set in a web view before it loads the URL.
type InitialCookie struct {
	Name     string `json:"name"`
	Value    string `json:"value"`
	Domain   string `json:"domain"`
	Path     string `json:"path,omitempty"`
	Secure   bool   `json:"secure,omitempty"`
	HTTPOnly bool   `json:"http_only,omitempty"`
}

// Cookies asks the client to have the person sign in on a web page and hand back
// what the page stored (or, where that cannot be done, the same values pasted).
type Cookies struct {
	URL               string          `json:"url"`
	UserAgent         string          `json:"user_agent,omitempty"`
	InitialCookies    []InitialCookie `json:"initial_cookies,omitempty"`
	Fields            []CookieField   `json:"fields"`
	ExtractJS         string          `json:"extract_js,omitempty"`
	WaitForURLPattern string          `json:"wait_for_url_pattern,omitempty"`
	Hidden            bool            `json:"hidden,omitempty"`
	JSRequired        bool            `json:"js_required,omitempty"`
}

// Step is one step of a login, in the one shape every network uses.
type Step struct {
	ProcessID    string          `json:"process_id"`
	StepID       string          `json:"step_id"`
	Type         string          `json:"type"` // user_input, display_and_wait, cookies, client_http, webauthn, complete
	Instructions Text            `json:"instructions,omitempty"`
	CanCancel    bool            `json:"can_cancel,omitempty"`
	Fields       []Field         `json:"fields,omitempty"`
	Display      *Display        `json:"display,omitempty"`
	Cookies      *Cookies        `json:"cookies,omitempty"`
	ClientHTTP   json.RawMessage `json:"client_http,omitempty"`
	WebAuthn     json.RawMessage `json:"webauthn,omitempty"`
	LoginID      string          `json:"login_id,omitempty"` // set on complete
}

// Login is one account of a person on a network.
type Login struct {
	ID    string `json:"id"`
	Name  string `json:"name"`
	State string `json:"state"` // CONNECTED, CONNECTING, TRANSIENT_DISCONNECT, BAD_CREDENTIALS, ...
	Phone string `json:"phone,omitempty"`
	Email string `json:"email,omitempty"`
	User  string `json:"username,omitempty"`
}

// Status is what a bridge says about itself and a person's logins on it.
type Status struct {
	NetworkID     string  `json:"network_id"`
	DisplayName   string  `json:"display_name"`
	CommandPrefix string  `json:"command_prefix,omitempty"`
	BridgeBot     string  `json:"bridge_bot,omitempty"`
	Flows         []Flow  `json:"flows"`
	Logins        []Login `json:"logins"`
	Version       string  `json:"api_version"`
}

// Contact is a person on a remote network.
type Contact struct {
	ID          string   `json:"id"`
	Name        string   `json:"name,omitempty"`
	Avatar      string   `json:"avatar,omitempty"` // mxc://
	Identifiers []string `json:"identifiers,omitempty"`
	MXID        string   `json:"mxid,omitempty"`
	DMRoom      string   `json:"dm_room,omitempty"`
}

// Features says which optional operations a bridge offers.
type Features struct {
	Contacts bool `json:"contacts"`
	Search   bool `json:"search"`
	CreateDM bool `json:"create_dm"`
}

// Provisioner is what the gateway needs of any bridge. Every method is for
// one Matrix user (mxid): the bridge keeps each person's logins apart.
type Provisioner interface {
	Ready(ctx context.Context) error
	Features() Features
	Status(ctx context.Context, mxid string) (*Status, error)
	StartLogin(ctx context.Context, mxid, flowID string) (*Step, error)
	// SubmitStep sends a step's answer. data is field id -> value for
	// user_input and name -> value for cookies; ignored for display_and_wait.
	SubmitStep(ctx context.Context, mxid, processID, stepID, stepType string, data json.RawMessage) (*Step, error)
	CancelLogin(ctx context.Context, mxid, processID string) error
	Logout(ctx context.Context, mxid, loginID string) error
	Contacts(ctx context.Context, mxid, loginID string) ([]Contact, error)
	Search(ctx context.Context, mxid, loginID, query string) ([]Contact, error)
	// CreateDM opens (or finds) a direct chat and returns its Matrix room id.
	CreateDM(ctx context.Context, mxid, loginID, identifier string) (*Contact, error)
	// GroupTypes lists the kinds of group the bridge can create (empty: none).
	GroupTypes(ctx context.Context, mxid string) ([]GroupType, error)
	// CreateGroup creates a group on the network.
	CreateGroup(ctx context.Context, mxid, loginID string, req GroupRequest) (*GroupCreated, error)
	// Resolve says who an identifier is, without opening a chat.
	Resolve(ctx context.Context, mxid, loginID, identifier string) (*Contact, error)
}
