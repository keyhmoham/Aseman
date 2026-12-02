'use strict';
// mautrix-linkedin (v0.2611.0, pkg/connector/tomatrix.go) converts LinkedIn messages to standard Matrix
// events: text, attachments, audio (an m.audio with its waveform), edits and link previews
// (com.beeper.linkpreviews, drawn by the generic plugin). It sets no fi.mau.linkedin.* key on a message
// (those strings are all login steps).

function renderMessage(input) {
  return 'null';
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
