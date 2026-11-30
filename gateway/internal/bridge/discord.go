package bridge

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"
)

// DiscordLegacy speaks mautrix-discord's own provisioning API, which predates
// the megabridge one (it is still released as v0.7.x): /v1/ping, /v1/login/token,
// /v1/logout. It is presented through the same Provisioner interface, so the
// rest of the gateway and every client never see the difference.
//
// Only token login is offered. The bridge's QR login is a WebSocket that streams
// codes, which does not fit the request/response step model and is left out
// rather than half-done.
type DiscordLegacy struct {
	e    Entry
	http *http.Client
}

// NewDiscordLegacy makes a client for mautrix-discord.
func NewDiscordLegacy(e Entry) *DiscordLegacy {
	if e.Prefix == "" {
		e.Prefix = "/_matrix/provision"
	}
	e.URL = strings.TrimRight(e.URL, "/")
	return &DiscordLegacy{e: e, http: &http.Client{Timeout: time.Minute}}
}

const discordFlow = "token"

func (d *DiscordLegacy) call(ctx context.Context, method, path, mxid string, body any, out any) error {
	var rd io.Reader
	if body != nil {
		raw, _ := json.Marshal(body)
		rd = bytes.NewReader(raw)
	}
	req, err := http.NewRequestWithContext(ctx, method, d.e.URL+d.e.Prefix+path+"?user_id="+url.QueryEscape(mxid), rd)
	if err != nil {
		return err
	}
	req.Header.Set("Authorization", "Bearer "+d.e.Secret)
	if rd != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	resp, err := d.http.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if resp.StatusCode >= 300 {
		e := &Error{Status: resp.StatusCode}
		if json.Unmarshal(raw, e) != nil || e.Code == "" {
			e.Code, e.Message = "M_UNKNOWN", strings.TrimSpace(string(raw))
		}
		return e
	}
	if out != nil && len(raw) > 0 {
		return json.Unmarshal(raw, out)
	}
	return nil
}

// Ready: the legacy bridge has no /ready, so its listener answering is enough.
func (d *DiscordLegacy) Ready(ctx context.Context) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, d.e.URL+"/_matrix/mau/live", nil)
	if err != nil {
		return err
	}
	resp, err := d.http.Do(req)
	if err != nil {
		return err
	}
	resp.Body.Close()
	return nil
}

// Features: the legacy API has no contacts, search or chat creation; chats
// appear as the person's Discord servers are bridged.
func (d *DiscordLegacy) Features() Features { return Features{} }

// Status maps /v1/ping.
func (d *DiscordLegacy) Status(ctx context.Context, mxid string) (*Status, error) {
	var p struct {
		Discord struct {
			LoggedIn  bool   `json:"logged_in"`
			Connected bool   `json:"connected"`
			ID        string `json:"id"`
		} `json:"discord"`
	}
	if err := d.call(ctx, http.MethodGet, "/v1/ping", mxid, nil, &p); err != nil {
		return nil, err
	}
	st := &Status{NetworkID: "discord", DisplayName: "Discord", CommandPrefix: "!discord", Version: "legacy-v1", Logins: []Login{},
		Flows: []Flow{{ID: discordFlow, Name: "Token", Description: "Log in with your Discord user token"}}}
	if p.Discord.LoggedIn {
		state := "TRANSIENT_DISCONNECT"
		if p.Discord.Connected {
			state = "CONNECTED"
		}
		st.Logins = append(st.Logins, Login{ID: p.Discord.ID, Name: p.Discord.ID, State: state})
	}
	return st, nil
}

// StartLogin asks for the token.
func (d *DiscordLegacy) StartLogin(_ context.Context, _, flowID string) (*Step, error) {
	if flowID != discordFlow {
		return nil, &Error{Status: http.StatusBadRequest, Code: "M_INVALID_PARAM", Message: "unknown login flow " + flowID}
	}
	return &Step{ProcessID: "discord-token", StepID: "fi.mau.discord.login.token", Type: "user_input",
		Instructions: "Paste your Discord user token.",
		Fields:       []Field{{ID: "token", Type: "token", Name: "Discord token", Description: "Your own account's token. Treat it like a password."}}}, nil
}

// SubmitStep logs in with the token.
func (d *DiscordLegacy) SubmitStep(ctx context.Context, mxid, _, stepID, stepType string, data json.RawMessage) (*Step, error) {
	if stepType != "user_input" {
		return nil, &Error{Status: http.StatusBadRequest, Code: "M_INVALID_PARAM", Message: "unsupported step type " + stepType}
	}
	var in map[string]string
	if json.Unmarshal(data, &in) != nil || strings.TrimSpace(in["token"]) == "" {
		return nil, &Error{Status: http.StatusBadRequest, Code: "M_MISSING_PARAM", Message: "token is required"}
	}
	var out struct {
		ID string `json:"id"`
	}
	if err := d.call(ctx, http.MethodPost, "/v1/login/token", mxid, map[string]string{"token": strings.TrimSpace(in["token"])}, &out); err != nil {
		// The legacy bridge answers a token Discord refused with 401, the status the gateway
		// reads as "the bridge refused our secret". They are told apart by the error code.
		var be *Error
		if errors.As(err, &be) && be.Status == http.StatusUnauthorized && be.Code == "FI.MAU.DISCORD.POST_LOGIN_CONNECTION_FAILED" {
			return nil, &Error{Status: http.StatusBadRequest, Code: be.Code, Message: "Discord did not accept that token. Copy it again, and check it is your own account's token."}
		}
		return nil, err
	}
	return &Step{ProcessID: "discord-token", StepID: "fi.mau.discord.login.complete", Type: "complete", LoginID: out.ID}, nil
}

// CancelLogin: a token login is a single request, so there is nothing to cancel.
func (d *DiscordLegacy) CancelLogin(context.Context, string, string) error { return nil }

// Logout ends the person's one Discord login.
func (d *DiscordLegacy) Logout(ctx context.Context, mxid, _ string) error {
	return d.call(ctx, http.MethodPost, "/v1/logout", mxid, map[string]string{}, nil)
}

func (d *DiscordLegacy) Contacts(context.Context, string, string) ([]Contact, error) {
	return nil, ErrUnsupported
}
func (d *DiscordLegacy) Search(context.Context, string, string, string) ([]Contact, error) {
	return nil, ErrUnsupported
}
func (d *DiscordLegacy) CreateDM(context.Context, string, string, string) (*Contact, error) {
	return nil, ErrUnsupported
}

// Connect builds the client for an entry's protocol.
func Connect(e Entry) (Provisioner, error) {
	switch e.Protocol {
	case "", "megabridge":
		return NewMega(e), nil
	case "discord-legacy":
		return NewDiscordLegacy(e), nil
	}
	return nil, fmt.Errorf("unknown bridge protocol %q for %s", e.Protocol, e.Platform)
}
