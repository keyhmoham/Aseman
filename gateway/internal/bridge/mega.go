package bridge

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"sync"
	"time"
)

// Entry is one bridge as the container describes it (bridges.json).
type Entry struct {
	// Platform is the platform id the gateway shows (see package platform).
	Platform string `json:"platform"`
	// URL is where the bridge listens, e.g. http://127.0.0.1:29317.
	URL string `json:"url"`
	// Secret is the bridge's provisioning shared secret.
	Secret string `json:"secret"`
	// Prefix is the provisioning path prefix. Default /_matrix/provision.
	Prefix string `json:"prefix,omitempty"`
	// Protocol is "megabridge" (default) or "discord-legacy".
	Protocol string `json:"protocol,omitempty"`
}

// Mega speaks the bridgev2 ("megabridge") provisioning API. Released
// bridges serve /v3; newer ones add /v4 for login steps. Which one a bridge
// has is probed once and remembered, so one gateway works across versions.
type Mega struct {
	e    Entry
	http *http.Client

	mu      sync.Mutex
	version string
}

// NewMega makes a client for a megabridge.
func NewMega(e Entry) *Mega {
	if e.Prefix == "" {
		e.Prefix = "/_matrix/provision"
	}
	e.URL = strings.TrimRight(e.URL, "/")
	return &Mega{e: e, http: &http.Client{Timeout: 5 * time.Minute}}
}

func (m *Mega) call(ctx context.Context, method, version, path, mxid string, query url.Values, body any, out any) error {
	q := url.Values{"user_id": {mxid}}
	for k, v := range query {
		q[k] = v
	}
	var rd io.Reader
	switch b := body.(type) {
	case nil:
		if method == http.MethodPost {
			rd = strings.NewReader("{}")
		}
	case json.RawMessage:
		rd = bytes.NewReader(b)
	default:
		raw, err := json.Marshal(b)
		if err != nil {
			return err
		}
		rd = bytes.NewReader(raw)
	}
	req, err := http.NewRequestWithContext(ctx, method, m.e.URL+m.e.Prefix+"/"+version+path+"?"+q.Encode(), rd)
	if err != nil {
		return err
	}
	req.Header.Set("Authorization", "Bearer "+m.e.Secret)
	if rd != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	resp, err := m.http.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 8<<20))
	if resp.StatusCode >= 300 {
		e := &Error{Status: resp.StatusCode}
		if json.Unmarshal(raw, e) != nil || e.Code == "" {
			e.Code, e.Message = "M_UNKNOWN", strings.TrimSpace(string(raw))
		}
		// A network without the operation answers 501, or an older bridge
		// does not know the endpoint at all.
		if e.Status == http.StatusNotImplemented || e.Code == "M_UNRECOGNIZED" {
			return ErrUnsupported
		}
		return e
	}
	if out != nil && len(raw) > 0 {
		return json.Unmarshal(raw, out)
	}
	return nil
}

// Ready reports whether the bridge is up.
func (m *Mega) Ready(ctx context.Context) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, m.e.URL+"/_matrix/mau/ready", nil)
	if err != nil {
		return err
	}
	resp, err := m.http.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 1<<10))
	if resp.StatusCode >= 300 {
		return fmt.Errorf("bridge not ready: %d", resp.StatusCode)
	}
	return nil
}

// Features: every megabridge has the optional endpoints and answers 501 for
// the ones its network lacks, so they are tried and reported as unsupported.
func (m *Mega) Features() Features { return Features{Contacts: true, Search: true, CreateDM: true} }

// stepVersion is the API version login steps use on this bridge.
func (m *Mega) stepVersion(ctx context.Context, mxid string) string {
	m.mu.Lock()
	v := m.version
	m.mu.Unlock()
	if v != "" {
		return v
	}
	v = "v3"
	if err := m.call(ctx, http.MethodGet, "v4", "/whoami", mxid, nil, nil, nil); err == nil {
		v = "v4"
	}
	m.mu.Lock()
	m.version = v
	m.mu.Unlock()
	return v
}

type rawWhoami struct {
	Network struct {
		ID          string `json:"network_id"`
		DisplayName string `json:"displayname"`
	} `json:"network"`
	Flows         []Flow `json:"login_flows"`
	BridgeBot     string `json:"bridge_bot"`
	CommandPrefix string `json:"command_prefix"`
	Logins        []struct {
		ID    string `json:"id"`
		Name  string `json:"name"`
		State struct {
			Event string `json:"state_event"`
		} `json:"state"`
		Profile struct {
			Phone    string `json:"phone"`
			Email    string `json:"email"`
			Username string `json:"username"`
			Name     string `json:"name"`
		} `json:"profile"`
	} `json:"logins"`
}

// Status asks the bridge who it is and what this person is logged in to.
func (m *Mega) Status(ctx context.Context, mxid string) (*Status, error) {
	v := m.stepVersion(ctx, mxid)
	var w rawWhoami
	if err := m.call(ctx, http.MethodGet, v, "/whoami", mxid, nil, nil, &w); err != nil {
		return nil, err
	}
	st := &Status{NetworkID: w.Network.ID, DisplayName: w.Network.DisplayName, CommandPrefix: w.CommandPrefix,
		BridgeBot: w.BridgeBot, Flows: w.Flows, Version: v, Logins: []Login{}}
	if st.Flows == nil {
		st.Flows = []Flow{}
	}
	for _, l := range w.Logins {
		name := l.Name
		if name == "" {
			name = l.Profile.Name
		}
		st.Logins = append(st.Logins, Login{ID: l.ID, Name: name, State: l.State.Event,
			Phone: l.Profile.Phone, Email: l.Profile.Email, User: l.Profile.Username})
	}
	return st, nil
}

type rawStep struct {
	LoginID      string `json:"login_id"`
	Type         string `json:"type"`
	StepID       string `json:"step_id"`
	Instructions Text   `json:"instructions"`
	Display      *struct {
		Type      string `json:"type"`
		Data      string `json:"data"`
		ImageURL  string `json:"image_url"`
		CanCancel bool   `json:"can_cancel"`
	} `json:"display_and_wait"`
	UserInput *struct {
		CanCancel bool    `json:"can_cancel"`
		Fields    []Field `json:"fields"`
	} `json:"user_input"`
	Cookies    *Cookies        `json:"cookies"`
	ClientHTTP json.RawMessage `json:"client_http"`
	WebAuthn   json.RawMessage `json:"webauthn"`
	Complete   *struct {
		UserLoginID string `json:"user_login_id"`
	} `json:"complete"`
}

// stepOf converts the bridge's step. process is the id the gateway keeps.
func stepOf(r *rawStep) *Step {
	s := &Step{ProcessID: r.LoginID, StepID: r.StepID, Type: r.Type, Instructions: r.Instructions}
	switch r.Type {
	case "display_and_wait":
		if r.Display != nil {
			s.Display = &Display{Kind: r.Display.Type, Data: r.Display.Data, ImageURL: r.Display.ImageURL}
			s.CanCancel = r.Display.CanCancel
		}
	case "user_input":
		if r.UserInput != nil {
			s.Fields, s.CanCancel = r.UserInput.Fields, r.UserInput.CanCancel
		}
	case "cookies":
		s.Cookies = r.Cookies
	case "client_http":
		s.ClientHTTP = r.ClientHTTP
	case "webauthn":
		s.WebAuthn = r.WebAuthn
	case "complete":
		if r.Complete != nil {
			s.LoginID = r.Complete.UserLoginID
		}
	}
	if s.Fields == nil && s.Type == "user_input" {
		s.Fields = []Field{}
	}
	return s
}

// StartLogin begins a login with the chosen flow and returns its first step.
func (m *Mega) StartLogin(ctx context.Context, mxid, flowID string) (*Step, error) {
	v := m.stepVersion(ctx, mxid)
	var r rawStep
	if err := m.call(ctx, http.MethodPost, v, "/login/start/"+url.PathEscape(flowID), mxid, nil, nil, &r); err != nil {
		return nil, err
	}
	return stepOf(&r), nil
}

// SubmitStep answers a step.
func (m *Mega) SubmitStep(ctx context.Context, mxid, processID, stepID, stepType string, data json.RawMessage) (*Step, error) {
	switch stepType {
	case "user_input", "cookies", "display_and_wait", "webauthn":
	default:
		return nil, &Error{Status: http.StatusBadRequest, Code: "M_INVALID_PARAM", Message: "unknown step type " + stepType}
	}
	if stepType == "display_and_wait" || len(bytes.TrimSpace(data)) == 0 {
		data = json.RawMessage("{}")
	}
	v := m.stepVersion(ctx, mxid)
	var r rawStep
	path := "/login/step/" + url.PathEscape(processID) + "/" + url.PathEscape(stepID) + "/" + stepType
	if err := m.call(ctx, http.MethodPost, v, path, mxid, nil, data, &r); err != nil {
		return nil, err
	}
	return stepOf(&r), nil
}

// CancelLogin abandons a login that is under way.
func (m *Mega) CancelLogin(ctx context.Context, mxid, processID string) error {
	return m.call(ctx, http.MethodPost, "v3", "/login/cancel/"+url.PathEscape(processID), mxid, nil, nil, nil)
}

// Logout removes one of the person's logins.
func (m *Mega) Logout(ctx context.Context, mxid, loginID string) error {
	return m.call(ctx, http.MethodPost, "v3", "/logout/"+url.PathEscape(loginID), mxid, nil, nil, nil)
}

func loginQuery(loginID string) url.Values {
	if loginID == "" {
		return nil
	}
	return url.Values{"login_id": {loginID}}
}

type rawContact struct {
	ID          string   `json:"id"`
	Name        string   `json:"name"`
	Avatar      string   `json:"avatar_url"`
	Identifiers []string `json:"identifiers"`
	MXID        string   `json:"mxid"`
	DMRoom      string   `json:"dm_room_mxid"`
}

func (r rawContact) contact() Contact {
	return Contact{ID: r.ID, Name: r.Name, Avatar: r.Avatar, Identifiers: r.Identifiers, MXID: r.MXID, DMRoom: r.DMRoom}
}

// Contacts lists the person's contacts on the network.
func (m *Mega) Contacts(ctx context.Context, mxid, loginID string) ([]Contact, error) {
	var out struct {
		Contacts []rawContact `json:"contacts"`
	}
	if err := m.call(ctx, http.MethodGet, "v3", "/contacts", mxid, loginQuery(loginID), nil, &out); err != nil {
		return nil, err
	}
	res := make([]Contact, 0, len(out.Contacts))
	for _, c := range out.Contacts {
		res = append(res, c.contact())
	}
	return res, nil
}

// Search looks people up on the network.
func (m *Mega) Search(ctx context.Context, mxid, loginID, query string) ([]Contact, error) {
	var out struct {
		Results []rawContact `json:"results"`
	}
	if err := m.call(ctx, http.MethodPost, "v3", "/search_users", mxid, loginQuery(loginID), map[string]string{"query": query}, &out); err != nil {
		return nil, err
	}
	res := make([]Contact, 0, len(out.Results))
	for _, c := range out.Results {
		res = append(res, c.contact())
	}
	return res, nil
}

// CreateDM opens a direct chat with the person the identifier names.
func (m *Mega) CreateDM(ctx context.Context, mxid, loginID, identifier string) (*Contact, error) {
	var r rawContact
	if err := m.call(ctx, http.MethodPost, "v3", "/create_dm/"+url.PathEscape(identifier), mxid, loginQuery(loginID), nil, &r); err != nil {
		return nil, err
	}
	c := r.contact()
	return &c, nil
}
