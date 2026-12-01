# Groups in the messengers

Aseman makes and manages groups only where the network's own bridge does. It does not fake a
feature a bridge lacks: a button that the bridge would ignore is not shown.

## What each network takes

*Creating* a group is stated by the bridge itself at runtime (`GET /v3/capabilities` →
`group_creation`): which kinds of group, which fields, their limits. The app's "New messenger group"
form is built from that answer, so a new bridge release changes the form without a new app.

*Changing* a group goes through Matrix events the bridge handles. A bridge acts on one only if its
connector implements the handler, and no API lists that, so the gateway holds a table
(`gateway/internal/platform`, `GroupSupport`) read from each connector's source
(`HandleMatrixMembership`, `HandleMatrixRoomName/Avatar/Topic`, `HandleMatrixPowerLevels`) at the pinned
release `v0.2611.0`:

| Network | Create | Rename | Topic | Picture | Add | Remove | Leave | Admin role |
|---|---|---|---|---|---|---|---|---|
| WhatsApp | yes (name, timer) | yes | yes | yes | yes | yes | yes | – |
| Signal | yes (name required, picture, timer) | yes | yes | yes | yes | yes | yes | yes |
| Telegram | yes (name, 1–200 people) | yes | – | yes | yes | yes | yes | – |
| Slack | group DM, channels | yes | yes | – | yes | yes | yes | – |
| Facebook, Instagram | yes | yes | – | yes | yes | yes | yes | – |
| LinkedIn | yes | yes | – | – | yes | yes | yes | – |
| Google Messages | yes (SMS/RCS group) | yes | – | – | – | – | – | – |
| X (Twitter) | – | yes | – | yes | add only | – | – | – |
| IRC | – | – | yes | – | – | – | yes | – |
| Discord | – (the legacy bridge has no Matrix side for it) | – | – | – | – | – | – | – |

"yes" means the connector handles that Matrix event; it does not promise every group of that network
allows it to every member.

## Who may do it

Two checks, both must pass:

1. **The person's power in the room.** Bridges mirror a network's roles as Matrix power levels (an admin
   is 50). The gateway reads the room's `m.room.power_levels` and works out what the person may do
   (a group that lets every member edit its details, as WhatsApp can, gives that power to everyone).
2. **What the bridge takes** (the table above).

The app shows a control only when both pass. Neither is trusted alone: Synapse checks the power level when
the change is written (a 403 is shown as "you are not allowed to do that in this group"), and the gateway
refuses a change the network cannot take before sending anything.

## What the network said

A change is written to Matrix as the person. The bridge then does it on the network and says so with a
`com.beeper.message_send_status` event in the room (the container turns `matrix.message_status_events` on).
The gateway waits up to 8 seconds for it and answers:

* `{ok: true}` – the network accepted it;
* `422 network_refused` – it did not; the bridge puts the room back as it was;
* `{pending: true}` – no answer in time; it may still go through;
* `{ok: true, unconfirmed: true}` – **leaving**: the bridge's answer goes to a room the person has just
  left, so it cannot be read. The app says "You left", not "confirmed".

Only the room's bridge bot is believed about a result.

## Safety rules in the gateway

* Only a ghost of the room's own network can be added (`@<network>_…:server`): a real Matrix user, or a user
  of another network, is refused.
* A person cannot remove themselves (they leave), the bridge bot, or change their own role.
* Group pictures: PNG/JPEG/WebP/GIF, 5 MB at most, stored on the homeserver.
* Every route that changes a group is listed in `api.GroupWriters` and pinned by a test, like the chat
  writers; nothing agent-driven may call them.

## Container settings this needed

* `matrix.message_status_events: true` – so results can be read.
* `bridge.bridge_matrix_leave: true` – **without it a bridge drops a Matrix leave** ("Dropping leave event"),
  and the person stays in the group on the network. Found on a real IRC bridge: the IRC server still listed
  the person after they left in the app.

## What was validated, and how

* Go: the power-level logic, the member list, the API routes against a fake homeserver and bridge that answer
  in the shape mautrix's `ToMSSEvent` produces; mutation checks on the ghost-only rule, the "only the bot's
  word" rule and the narrowing by network support.
* A **real bridge** (mautrix-irc) and a real IRC server (Ergo), driven through the app's own client
  (`app/test/features/bridges/groups_real_test.dart`, env-gated): a channel the person did not make shows
  its operator as an admin and the person may not set the topic (403); a channel the person made lets them set
  it, the bridge's SUCCESS arrives, and the IRC peer sees the `TOPIC`; leaving in the app sends a `PART` and
  removes the person from the IRC channel; a change the bridge cannot do comes back as
  `FAIL_RETRIABLE / m.event_not_handled`.

## Not validated

* **No WhatsApp, Signal, Telegram, Slack or Meta account was used.** Their rows come from reading the
  connectors, not from running them. Creating a group, adding and removing people and admin roles were
  tested against fakes of the bridge's API, not a live network.
* The disappearing-message timer, pictures and "failed participants" are passed through as the bridge
  documents them and not seen end to end.
* Joining an existing group by link or code, group settings (who may send, approval to join) and
  announcement-only groups are not offered.
* Not run on a device or in a browser.
