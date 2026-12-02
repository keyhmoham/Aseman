'use strict';
// What mautrix-slack (v0.2611.0) sends that a client can draw beyond the standard events:
//   a notice "Huddle ended" (pkg/connector/handleslack.go) when a huddle in a channel ends
//   a notice "Failed to convert Slack message blocks" (pkg/msgconv) when a message's layout could not be read
//   senders that are bots carry " (bot)" after their name (the bridge's default displayname template)
//   link unfurls as com.beeper.linkpreviews (drawn by the generic plugin)
// Slack emits no fi.mau.slack.* key on a message: fi.mau.slack.reaction is on a reaction event
// (a custom emoji) and the app already draws reactions. Threads, edits, deletions and files are standard
// Matrix events; the workspace and channel are the chat's own fields.

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function renderMessage(input) {
  var m = input.message || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [] };
  var body = String(m.body || '');
  if (m.kind === 'notice' && body === 'Huddle ended') out.above.push(tag('Huddle ended', 'call', 'muted'));
  if (m.kind === 'notice' && body === 'Failed to convert Slack message blocks') out.above.push(tag('Slack sent a layout that could not be shown here', 'report_gmailerrorred', 'muted'));
  if (m.sender && !m.sender.me && /\(bot\)$/.test(String(m.sender.name || ''))) out.above.push(tag('Bot', 'bot', 'muted'));
  if (!out.above.length) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
