'use strict';
// What every network can have in a message: polls, locations, link previews and the
// notices a bridge leaves when it could not convert something. Network-specific plugins
// add to this; the host merges what each returns.
//
// A hook takes one JSON value and returns a JSON string.
//   renderMessage({message, chat})  -> {above: [node], body: node|null, below: [node], media: {...}} or null
//   onAction({handler, data, message, chat}) -> {actions: [...]} (see the host's action list)
//   composerActions({chat}) -> [{id, label, icon, action}]
// A node is {type, props, events?}; the host draws it with Aseman's own widgets.

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function parseGeo(s) {
  var p = String(s || '').split(';')[0].split(',');
  var lat = parseFloat(p[0]), lon = parseFloat(p[1]);
  return isFinite(lat) && isFinite(lon) ? { lat: lat, lon: lon } : null;
}

function pollNode(m, chat) {
  var p = m.poll;
  var caps = (chat && chat.caps) || {};
  return {
    type: 'ChatPoll',
    key: 'poll-' + m.id,
    props: {
      question: p.question,
      answers: p.answers,
      maxSelections: p.max_selections,
      voters: p.voters,
      disclosed: p.disclosed,
      ended: p.ended,
      // The vote goes to the network only where its bridge takes polls.
      canVote: !p.ended && caps.poll !== false
    },
    events: { vote: 'vote' }
  };
}

function locationNode(m, n) {
  var geo = parseGeo(m.location);
  if (!geo) return null;
  var ext = n['org.matrix.msc3488.location'] || {};
  return {
    type: 'ChatLocation',
    props: { lat: geo.lat, lon: geo.lon, title: ext.description || 'Location', caption: '' },
    events: { open: 'open_location' }
  };
}

function previewNodes(n) {
  var list = n['com.beeper.linkpreviews'];
  var out = [];
  if (!list || !list.length) return out;
  for (var i = 0; i < list.length && i < 3; i++) {
    var p = list[i];
    var url = p['matched_url'] || p['og:url'];
    if (!url) continue;
    out.push({
      type: 'ChatLinkPreview',
      props: { url: url, title: p['og:title'] || '', description: p['og:description'] || '', image: p['og:image'] || '' },
      events: { open: 'open_url' }
    });
  }
  return out;
}

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {}, chat = input.chat || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [] };
  if (m.poll) out.body = pollNode(m, chat);
  else if (m.kind === 'location') out.body = locationNode(m, n);
  out.below = previewNodes(n);
  // A bridge says so when it could not turn a message into something a client can show.
  for (var k in n) {
    if (k.indexOf('.undecryptable') > 0) out.above.push(tag('Could not be decrypted yet. It will appear when it can.', 'lock_clock', 'warn'));
    else if (k.indexOf('.unsupported') > 0 || k === 'com.beeper.unsupported_event') out.above.push(tag('This kind of message is not supported here', 'report_gmailerrorred', 'muted'));
  }
  if (!out.body && !out.above.length && !out.below.length) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  var d = input.data || {}, m = input.message || {};
  switch (input.handler) {
    case 'vote':
      return JSON.stringify({ actions: [{ type: 'vote', poll: m.id, answers: d.answers || [] }] });
    case 'open_url':
      return JSON.stringify({ actions: [{ type: 'open_url', url: d.url }] });
    case 'open_location': {
      var geo = parseGeo(m.location);
      if (!geo) return JSON.stringify({ actions: [] });
      return JSON.stringify({ actions: [{ type: 'open_url', url: 'https://www.openstreetmap.org/?mlat=' + geo.lat + '&mlon=' + geo.lon + '#map=16/' + geo.lat + '/' + geo.lon }] });
    }
    default:
      return JSON.stringify({ actions: [] });
  }
}

function composerActions(input) {
  var caps = (input.chat && input.chat.caps) || {};
  var out = [];
  // Polls are offered only where the room's bridge declares it takes them.
  if (caps.poll) out.push({ id: 'poll', label: 'Poll', icon: 'poll', action: { type: 'dialog', kind: 'poll' } });
  return JSON.stringify(out);
}
