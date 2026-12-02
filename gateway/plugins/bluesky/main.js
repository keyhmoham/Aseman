'use strict';
// mautrix-bluesky (v0.2510.0, pkg/connector/handlebsky.go) converts chat messages to standard Matrix events.
// It sends two notices: "Unsupported message" (a message type it does not convert, drawn here) and
// "Deleted message" (the text says it already).

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function renderMessage(input) {
  var m = input.message || {};
  if (m.redacted || m.kind !== 'notice') return 'null';
  var body = String(m.body || '');
  if (body === 'Unsupported message') return JSON.stringify({ above: [tag('This kind of message is not supported here. Open it on Bluesky.', 'report_gmailerrorred', 'muted')], body: null, below: [] });
  return 'null';
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
