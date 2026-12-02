'use strict';
// mautrix-twitter (v0.5.0, pkg/connector/msgconv.go) converts direct messages to standard Matrix events:
// text, images, video and GIFs (flagged fi.mau.gif / fi.mau.loop / fi.mau.autoplay in the media's info),
// audio, link previews (com.beeper.linkpreviews, drawn by the generic plugin) and replies. When an
// attachment cannot be converted it sends a notice, drawn here.

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function renderMessage(input) {
  var m = input.message || {};
  if (m.redacted) return 'null';
  if (m.kind === 'notice' && String(m.body || '') === 'Failed to convert attachment from Twitter') {
    return JSON.stringify({ above: [tag('An attachment could not be shown here. Open it on X.', 'image_not_supported', 'warn')], body: null, below: [] });
  }
  return 'null';
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
