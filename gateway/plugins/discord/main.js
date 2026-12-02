'use strict';
// What mautrix-discord (v0.7.7, legacy bridge) adds to a message:
//   fi.mau.discord.webhook_metadata  the webhook that sent it
//   fi.mau.discord.gifv              a Discord "gifv" (a looping video)
//   com.beeper.per_message_profile   a webhook or relayed sender's own name and picture (generic plugin)
//   com.beeper.linkpreviews          embeds, as link previews (generic plugin)
//   page.codeberg.everypizza.msc4193.spoiler   a spoiler attachment (generic plugin)
// Threads, replies, reactions (custom emoji as fi.mau.discord.reaction on the reaction itself), stickers
// and mentions are standard Matrix events the app already draws. Slash commands, voice channels and
// stage channels have no Matrix side in the legacy bridge.

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {}, info = n.info || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [] };
  if (n['fi.mau.discord.webhook_metadata']) out.above.push(tag('Sent by a webhook', 'webhook', 'muted'));
  if (n['fi.mau.discord.gifv'] || info['fi.mau.discord.gifv']) out.above.push(tag('GIF', 'gif', 'muted'));
  if (!out.above.length) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
