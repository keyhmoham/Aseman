package bridge

import (
	"context"
	"net/http"
	"net/url"
	"sort"
)

// GroupField says whether a bridge takes one field when a group is created, and its limits.
// It is the bridge's own statement (GET /v3/capabilities), passed on as it is.
type GroupField struct {
	Allowed   bool `json:"allowed"`
	Required  bool `json:"required,omitempty"`
	MinLength int  `json:"min_length,omitempty"`
	MaxLength int  `json:"max_length,omitempty"`
	// Settings is for the disappearing-messages field: the timers the network allows.
	Settings *DisappearSettings `json:"settings,omitempty"`
}

// DisappearSettings are the disappearing-message timers a network accepts.
type DisappearSettings struct {
	Types  []string `json:"types"`
	Timers []int64  `json:"timers,omitempty"` // milliseconds
}

// GroupType is one kind of group a network can create ("group", "public-channel"...).
type GroupType struct {
	ID           string     `json:"id"`
	Description  string     `json:"description"`
	Name         GroupField `json:"name"`
	Username     GroupField `json:"username"`
	Avatar       GroupField `json:"avatar"`
	Topic        GroupField `json:"topic"`
	Disappear    GroupField `json:"disappear"`
	Participants GroupField `json:"participants"`
	Parent       GroupField `json:"parent"`
}

type rawGroupType struct {
	Description  string     `json:"type_description"`
	Name         GroupField `json:"name"`
	Username     GroupField `json:"username"`
	Avatar       GroupField `json:"avatar"`
	Topic        GroupField `json:"topic"`
	Disappear    GroupField `json:"disappear"`
	Participants GroupField `json:"participants"`
	Parent       GroupField `json:"parent"`
}

// GroupTypes asks the bridge which groups it can create. An empty list means none.
func (m *Mega) GroupTypes(ctx context.Context, mxid string) ([]GroupType, error) {
	var out struct {
		Groups map[string]rawGroupType `json:"group_creation"`
	}
	if err := m.call(ctx, http.MethodGet, "v3", "/capabilities", mxid, nil, nil, &out); err != nil {
		return nil, err
	}
	types := make([]GroupType, 0, len(out.Groups))
	for id, g := range out.Groups {
		types = append(types, GroupType{ID: id, Description: g.Description, Name: g.Name, Username: g.Username,
			Avatar: g.Avatar, Topic: g.Topic, Disappear: g.Disappear, Participants: g.Participants, Parent: g.Parent})
	}
	sort.Slice(types, func(i, j int) bool { return types[i].ID < types[j].ID })
	return types, nil
}

// GroupRequest is a group to create.
type GroupRequest struct {
	Type  string
	Name  string
	Topic string
	// Avatar is an mxc:// URI the person uploaded.
	Avatar   string
	Username string
	// Participants are the network's user ids (or ghost MXIDs; the bridge accepts both).
	Participants []string
	// DisappearMS is a disappearing-messages timer in milliseconds; 0 is off.
	DisappearMS int64
}

// GroupCreated is the group the bridge made.
type GroupCreated struct {
	ID   string `json:"id"`
	MXID string `json:"mxid"`
	// Failed are the people the network would not add, with why.
	Failed map[string]FailedParticipant `json:"failed_participants,omitempty"`
}

// FailedParticipant is one person who could not be added when a group was created.
type FailedParticipant struct {
	Reason string `json:"reason"`
}

// CreateGroup creates a group on the network and its Matrix room.
func (m *Mega) CreateGroup(ctx context.Context, mxid, loginID string, req GroupRequest) (*GroupCreated, error) {
	body := map[string]any{}
	if req.Name != "" {
		body["name"] = map[string]string{"name": req.Name}
	}
	if req.Topic != "" {
		body["topic"] = map[string]string{"topic": req.Topic}
	}
	if req.Avatar != "" {
		body["avatar"] = map[string]string{"url": req.Avatar}
	}
	if req.Username != "" {
		body["username"] = req.Username
	}
	if len(req.Participants) > 0 {
		body["participants"] = req.Participants
	}
	if req.DisappearMS > 0 {
		body["disappear"] = map[string]any{"type": "after_send", "timer": req.DisappearMS}
	}
	var out GroupCreated
	if err := m.call(ctx, http.MethodPost, "v3", "/create_group/"+url.PathEscape(req.Type), mxid, loginQuery(loginID), body, &out); err != nil {
		return nil, err
	}
	return &out, nil
}

// Resolve finds who an identifier names on the network without opening a chat: the person's
// network id and the Matrix user of their ghost (what a group invites).
func (m *Mega) Resolve(ctx context.Context, mxid, loginID, identifier string) (*Contact, error) {
	var r rawContact
	if err := m.call(ctx, http.MethodGet, "v3", "/resolve_identifier/"+url.PathEscape(identifier), mxid, loginQuery(loginID), nil, &r); err != nil {
		return nil, err
	}
	c := r.contact()
	return &c, nil
}

// The discord bridge here is the pre-bridgev2 one: it has no group endpoints.
func (d *DiscordLegacy) GroupTypes(context.Context, string) ([]GroupType, error) { return nil, nil }
func (d *DiscordLegacy) CreateGroup(context.Context, string, string, GroupRequest) (*GroupCreated, error) {
	return nil, ErrUnsupported
}
func (d *DiscordLegacy) Resolve(context.Context, string, string, string) (*Contact, error) {
	return nil, ErrUnsupported
}
