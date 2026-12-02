'use strict';
// mautrix-gmessages (v0.2611.0) converts SMS and RCS messages to standard Matrix events. The only keys it
// sets are fi.mau.gmessages.emoji (on a reaction event) and fi.mau.gmessages.raw_debug_data (the message's
// raw protobuf for debugging: the gateway drops it, a client has nothing to draw from it), so there is no
// network-specific structure on a message to draw: text, media,
// replies, reactions and locations are the app's own, and link previews are drawn by the generic plugin.
// What the room can take (RCS or SMS: reactions, edits, files, typing) is the room's own declaration.

function renderMessage(input) {
  return 'null';
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
