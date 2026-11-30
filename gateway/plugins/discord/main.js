'use strict';
// What mautrix-discord adds to a message (keys read from its source):
//   com.beeper.per_message_profile  a webhook or relayed sender's own name and picture
//   fi.mau.discord.webhook_metadata the webhook that sent it
//   fi.mau.discord.gifv             a Discord "gifv" (a looping video)
// Link previews (com.beeper.linkpreviews) are drawn by the generic plugin.

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [] };
  var prof = n['com.beeper.per_message_profile'];
  if (prof && prof.displayname) out.above.push(tag(prof.displayname + ' · via webhook', 'webhook', 'muted'));
  else if (n['fi.mau.discord.webhook_metadata']) out.above.push(tag('Sent by a webhook', 'webhook', 'muted'));
  if (!out.above.length) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
