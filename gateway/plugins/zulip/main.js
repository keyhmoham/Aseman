'use strict';
// mautrix-zulip (v0.2511.0) sets no network-specific key on a message (its only fi.mau.zulip.* strings
// are login steps), so its messages are drawn by the app and the generic plugin from the standard events.

function renderMessage(input) {
  return 'null';
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
