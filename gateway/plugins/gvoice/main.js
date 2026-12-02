'use strict';
// What mautrix-gvoice (v0.2611.0, pkg/connector/handlegvoice.go) sends beyond SMS and MMS:
//   call notices ("Voice call", "Missed voice call", "Unanswered voice call", "Recorded voice call"), each with
//   com.beeper.action_message {type: "call", call_type: "voice"}: drawn by the generic plugin
//   voicemails, as a message whose text begins "Voicemail" followed by the transcript or the length
//   fi.mau.gvoice.unsupported_message_data: a message type the bridge could not convert (generic plugin)

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function renderMessage(input) {
  var m = input.message || {};
  if (m.redacted) return 'null';
  var body = String(m.body || '');
  if (m.kind !== 'notice' && /^Voicemail(\s|:|$)/.test(body) && !m.media) {
    return JSON.stringify({ above: [tag('Voicemail', 'voicemail', 'info')], body: null, below: [] });
  }
  return 'null';
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
