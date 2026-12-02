'use strict';
// mautrix-irc converts channel and private messages to standard Matrix events: text, /me actions as
// emotes, notices as notices, topics and membership as room state. It sets no network-specific key on
// a message; the room's own declaration says what it takes (no edits, no reactions, no files).

function renderMessage(input) {
  return 'null';
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
