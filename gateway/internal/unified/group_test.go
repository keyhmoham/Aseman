package unified

import "testing"

func TestPowerLevelsUseTheSpecsDefaults(t *testing.T) {
	pl := ParsePowerLevels(nil)
	if pl.Kick != 50 || pl.StateDefault != 50 || pl.Invite != 0 || pl.UsersDefault != 0 {
		t.Fatalf("defaults wrong: %+v", pl)
	}
	// A broken event is not trusted either.
	if got := ParsePowerLevels([]byte(`{"users": 5}`)); got.Kick != 50 {
		t.Fatalf("broken event: %+v", got)
	}
}

func TestPowerLevelsAreReadWhateverNumberFormTheServerSends(t *testing.T) {
	pl := ParsePowerLevels([]byte(`{"users":{"@a:srv":100,"@b:srv":"50","@c:srv":25.0},"kick":75,"invite":"50","events":{"m.room.name":0},"state_default":100}`))
	if pl.Level("@a:srv") != 100 || pl.Level("@b:srv") != 50 || pl.Level("@c:srv") != 25 {
		t.Fatalf("levels: %+v", pl.Users)
	}
	if pl.Kick != 75 || pl.Invite != 50 || pl.StateDefault != 100 {
		t.Fatalf("thresholds: %+v", pl)
	}
	if pl.Level("@nobody:srv") != 0 {
		t.Fatal("unknown users are at users_default")
	}
}

func TestWhatAPersonMayDoFollowsTheirLevelAgainstTheRoom(t *testing.T) {
	// An ordinary member of a group where only admins edit the group and add people.
	pl := ParsePowerLevels([]byte(`{"users":{"` + me + `":0},"invite":50,"kick":50,"state_default":50,"events":{"m.room.name":50}}`))
	c := pl.Can(me)
	if c.Rename || c.Topic || c.Avatar || c.Invite || c.Kick || c.Roles {
		t.Fatalf("a member of a locked group can do nothing: %+v", c)
	}
	// The same person as an admin.
	pl = ParsePowerLevels([]byte(`{"users":{"` + me + `":50},"invite":50,"kick":50,"state_default":50}`))
	c = pl.Can(me)
	if !c.Rename || !c.Topic || !c.Avatar || !c.Invite || !c.Kick || !c.Roles {
		t.Fatalf("an admin can: %+v", c)
	}
	// A group where anyone may change the name (WhatsApp's "all members can edit group info").
	pl = ParsePowerLevels([]byte(`{"users":{"` + me + `":0},"events":{"m.room.name":0,"m.room.topic":0,"m.room.avatar":0}}`))
	c = pl.Can(me)
	if !c.Rename || !c.Topic || !c.Avatar || c.Roles || c.Kick {
		t.Fatalf("open group info only: %+v", c)
	}
}

func member(id, ms, name string) MemberEvent {
	return MemberEvent{UserID: id, Membership: ms, Name: name}
}

func TestTheMemberListShowsAdminsFirstThenByName_AndHidesTheBridgeBot(t *testing.T) {
	pl := ParsePowerLevels([]byte(`{"users":{"` + me + `":50,"@whatsapp_1:srv":50,"@bot:srv":100}}`))
	list := GroupMembers([]MemberEvent{
		member("@whatsapp_3:srv", "join", "Zed"),
		member("@whatsapp_2:srv", "join", "amy"),
		member("@whatsapp_1:srv", "join", "Bob"),
		member(me, "join", "Me"),
		member("@bot:srv", "join", "Bridge bot"),
		member("@whatsapp_4:srv", "invite", "Cleo"),
		member("@whatsapp_5:srv", "leave", "Gone"),
		member("@whatsapp_6:srv", "ban", "Banned"),
	}, pl, me, "@bot:srv")
	var names []string
	for _, m := range list {
		names = append(names, m.Name)
	}
	want := []string{"Me", "Bob", "amy", "Zed", "Cleo"}
	if len(names) != len(want) {
		t.Fatalf("got %v want %v", names, want)
	}
	for i := range want {
		if names[i] != want[i] {
			t.Fatalf("got %v want %v", names, want)
		}
	}
	if list[0].Role != "admin" || !list[0].Me || list[4].Role != "member" || !list[4].Pending {
		t.Fatalf("roles/flags: %+v", list)
	}
}

func TestOnlySomeoneBelowYouCanBeRemovedOrChanged(t *testing.T) {
	pl := ParsePowerLevels([]byte(`{"users":{"` + me + `":50,"@a:srv":50,"@b:srv":0,"@owner:srv":100}}`))
	list := GroupMembers([]MemberEvent{member("@a:srv", "join", "A"), member("@b:srv", "join", "B"), member("@owner:srv", "join", "Owner"), member(me, "join", "Me")}, pl, me, "")
	by := map[string]GroupMember{}
	for _, m := range list {
		by[m.Name] = m
	}
	if !by["B"].CanRemove || !by["B"].CanSetRole {
		t.Errorf("a plain member can be removed by an admin: %+v", by["B"])
	}
	if by["A"].CanRemove || by["A"].CanSetRole {
		t.Errorf("an equal cannot be: %+v", by["A"])
	}
	if by["Owner"].CanRemove || by["Owner"].CanSetRole {
		t.Errorf("someone above cannot be: %+v", by["Owner"])
	}
	if by["Me"].CanRemove || by["Me"].CanSetRole {
		t.Errorf("you leave a group, you do not remove yourself: %+v", by["Me"])
	}
}

func TestAMemberWithoutANameIsShownByTheirIdNotBlank(t *testing.T) {
	list := GroupMembers([]MemberEvent{member("@whatsapp_15551234567:srv", "join", "")}, ParsePowerLevels(nil), me, "")
	if list[0].Name != "whatsapp_15551234567" {
		t.Fatalf("name: %q", list[0].Name)
	}
}
