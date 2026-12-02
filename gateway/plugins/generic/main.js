'use strict';
// What every network can have in a message: polls, locations, link previews, and what the shared
// part of every bridge (mautrix bridgev2) adds to a message whatever the network:
//
//   com.beeper.action_message      {type: "call", call_type: "voice"|"video"} a call notice,
//                                  {type: "disappearing_timer", timer} (mautrix-whatsapp),
//                                  {type: "message_history_notice"}, {type: "telegram_supergroup_upgrade"}
//   com.beeper.disappearing_timer  {type, timer} the message disappears after `timer` ms
//   com.beeper.view_limited        {type: "count"|"time", count, time} view-once media
//   com.beeper.per_message_profile {id, displayname, avatar_url} a sender with a name of its own
//                                  (a Discord webhook, a Telegram guest, a relayed sender)
//   *.undecryptable, *.unsupported*, com.beeper.unsupported_event  the bridge could not convert it
//   info: page.codeberg.everypizza.msc4193.spoiler  the media is a spoiler
//
// Network-specific plugins add to this; the host merges what each returns.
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

// "1 day", "2 hours", "90 seconds": a timer in milliseconds, in the largest unit that divides it.
function duration(ms) {
  var s = Math.round(Number(ms) / 1000);
  if (!isFinite(s) || s <= 0) return '';
  var units = [['day', 86400], ['hour', 3600], ['minute', 60], ['second', 1]];
  for (var i = 0; i < units.length; i++) {
    if (s % units[i][1] === 0 || i === units.length - 1) {
      var n = Math.round(s / units[i][1]);
      return n + ' ' + units[i][0] + (n === 1 ? '' : 's');
    }
  }
  return s + ' seconds';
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

// A notice the bridge sent about something that happened in the chat, not something a person wrote.
function actionTags(n, out) {
  var am = n['com.beeper.action_message'];
  if (!am) return;
  switch (am.type) {
    case 'call':
      if (am.call_type === 'video') out.above.push(tag('Video call', 'videocam', 'muted'));
      else if (am.call_type === 'voice') out.above.push(tag('Voice call', 'call', 'muted'));
      else out.above.push(tag('Call', 'call', 'muted'));
      break;
    case 'disappearing_timer':
      out.above.push(tag(am.timer > 0 ? 'Disappearing messages: ' + duration(am.timer) : 'Disappearing messages are off', 'timer', 'muted'));
      break;
    case 'message_history_notice':
      out.above.push(tag('Older messages are not shown here', 'history', 'muted'));
      break;
    case 'telegram_supergroup_upgrade':
      out.above.push(tag('This group was upgraded to a supergroup', 'group_add', 'muted'));
      break;
  }
}

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {}, info = n.info || {}, chat = input.chat || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [], media: null };
  if (m.poll) out.body = pollNode(m, chat);
  else if (m.kind === 'location') out.body = locationNode(m, n);
  out.below = previewNodes(n);
  actionTags(n, out);

  // A sender with a name of its own: a webhook, a relayed person, a guest.
  var prof = n['com.beeper.per_message_profile'];
  if (prof && prof.displayname) out.above.push(tag('Sent as ' + prof.displayname, 'person', 'muted'));

  var dt = n['com.beeper.disappearing_timer'];
  if (dt && dt.timer > 0) out.below.push(tag('Disappears ' + duration(dt.timer) + ' after it is read', 'timer', 'muted'));

  var vl = n['com.beeper.view_limited'];
  if (vl) out.above.push(tag(vl.type === 'count' && vl.count > 1 ? 'Can be viewed ' + vl.count + ' times' : 'View once', 'visibility_off', 'warn'));

  // The media itself is flagged: the host blurs a spoiler until it is tapped.
  if (info['page.codeberg.everypizza.msc4193.spoiler'] || n['page.codeberg.everypizza.msc4193.spoiler']) out.media = { spoiler: true };

  // A bridge says so when it could not turn a message into something a client can show.
  for (var k in n) {
    if (k.indexOf('.undecryptable') > 0) out.above.push(tag('Could not be decrypted yet. It will appear when it can.', 'lock_clock', 'warn'));
    else if (k.indexOf('.unsupported') > 0 || k === 'com.beeper.unsupported_event') out.above.push(tag('This kind of message is not supported here', 'report_gmailerrorred', 'muted'));
  }
  if (!out.body && !out.above.length && !out.below.length && !out.media) return 'null';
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
