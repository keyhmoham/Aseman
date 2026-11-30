package matrix

import (
	"context"
	"net/http"
	"net/url"
)

// Members lists a room's members whose membership is one of the given values
// ("join", "invite"); none means every member.
func (u *User) Members(ctx context.Context, roomID string, memberships ...string) ([]Event, error) {
	var out struct {
		Chunk []Event `json:"chunk"`
	}
	path := "/_matrix/client/v3/rooms/" + esc(roomID) + "/members"
	var all []Event
	if len(memberships) == 0 {
		if err := u.c.do(ctx, http.MethodGet, path, u.q(nil), nil, &out); err != nil {
			return nil, err
		}
		return out.Chunk, nil
	}
	for _, m := range memberships {
		out.Chunk = nil
		if err := u.c.do(ctx, http.MethodGet, path, u.q(url.Values{"membership": {m}}), nil, &out); err != nil {
			return nil, err
		}
		all = append(all, out.Chunk...)
	}
	return all, nil
}

// StateEvent reads one state event of a room into out.
func (u *User) StateEvent(ctx context.Context, roomID, eventType, stateKey string, out any) error {
	path := "/_matrix/client/v3/rooms/" + esc(roomID) + "/state/" + esc(eventType) + "/" + esc(stateKey)
	return u.c.do(ctx, http.MethodGet, path, u.q(nil), nil, out)
}

// SetState writes a state event and returns its id.
func (u *User) SetState(ctx context.Context, roomID, eventType, stateKey string, content any) (string, error) {
	var out struct {
		EventID string `json:"event_id"`
	}
	path := "/_matrix/client/v3/rooms/" + esc(roomID) + "/state/" + esc(eventType) + "/" + esc(stateKey)
	if err := u.c.do(ctx, http.MethodPut, path, u.q(nil), content, &out); err != nil {
		return "", err
	}
	return out.EventID, nil
}

// Invite invites a user to a room.
func (u *User) Invite(ctx context.Context, roomID, userID string) error {
	return u.c.do(ctx, http.MethodPost, "/_matrix/client/v3/rooms/"+esc(roomID)+"/invite", u.q(nil), map[string]any{"user_id": userID}, nil)
}

// Kick removes a user from a room.
func (u *User) Kick(ctx context.Context, roomID, userID, reason string) error {
	body := map[string]any{"user_id": userID}
	if reason != "" {
		body["reason"] = reason
	}
	return u.c.do(ctx, http.MethodPost, "/_matrix/client/v3/rooms/"+esc(roomID)+"/kick", u.q(nil), body, nil)
}

// Leave leaves a room.
func (u *User) Leave(ctx context.Context, roomID string) error {
	return u.c.do(ctx, http.MethodPost, "/_matrix/client/v3/rooms/"+esc(roomID)+"/leave", u.q(nil), map[string]any{}, nil)
}

// Forget drops a room the person has left from their list.
func (u *User) Forget(ctx context.Context, roomID string) error {
	return u.c.do(ctx, http.MethodPost, "/_matrix/client/v3/rooms/"+esc(roomID)+"/forget", u.q(nil), map[string]any{}, nil)
}
