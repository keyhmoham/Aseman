'use strict';
// What mautrix-telegram adds to a message (keys read from its source, pkg/connector/tomatrix.go):
//   fi.mau.telegram.contact   {user_id, first_name, last_name, phone_number, vcard}
//   fi.mau.telegram.dice      {emoticon, value}
//   fi.mau.telegram.venue_id  (a place: the location's own text is in org.matrix.msc3488.location)
//   fi.mau.telegram.sponsored (a sponsored message)
//   info: fi.mau.telegram.spoiler (the media is a spoiler), fi.mau.telegram.round_message (a video note),
//         fi.mau.telegram.live_photo

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

var DICE = { '🎲': 'Dice', '🎯': 'Darts', '🏀': 'Basketball', '⚽': 'Football', '🎳': 'Bowling', '🎰': 'Slot machine' };

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {}, info = n.info || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [], media: null };

  var c = n['fi.mau.telegram.contact'];
  if (c) {
    var name = ((c.first_name || '') + ' ' + (c.last_name || '')).replace(/^\s+|\s+$/g, '') || 'Contact';
    out.body = {
      type: 'ChatCard',
      props: {
        icon: 'contact_page',
        title: name,
        subtitle: c.phone_number ? '+' + String(c.phone_number).replace(/^\+/, '') : '',
        lines: [],
        actions: c.phone_number ? [{ id: 'copy_phone', label: 'Copy number' }] : []
      },
      events: { action: 'contact_action' }
    };
  }

  var dice = n['fi.mau.telegram.dice'];
  if (dice) {
    out.body = { type: 'ChatBig', props: { text: String(dice.emoticon || '🎲'), caption: (DICE[dice.emoticon] || 'Dice') + ': ' + dice.value } };
  }

  if (n['fi.mau.telegram.sponsored']) out.above.push(tag('Sponsored', 'campaign', 'warn'));
  if (n['fi.mau.telegram.venue_id']) out.above.push(tag('A place', 'place', 'muted'));

  // A flag on the media itself: the host blurs a spoiler until tapped and cuts a video note round.
  if (info['fi.mau.telegram.spoiler'] || n['page.codeberg.everypizza.msc4193.spoiler']) out.media = { spoiler: true };
  if (info['fi.mau.telegram.round_message']) out.media = Object.assign(out.media || {}, { shape: 'circle' });
  if (info['fi.mau.telegram.live_photo']) out.above.push(tag('Live photo', 'motion_photos_on', 'muted'));

  if (!out.body && !out.above.length && !out.media) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  if (input.handler === 'contact_action' && input.data && input.data.id === 'copy_phone') {
    var c = ((input.message || {}).native || {})['fi.mau.telegram.contact'] || {};
    return JSON.stringify({ actions: [{ type: 'copy', text: '+' + String(c.phone_number || '').replace(/^\+/, ''), toast: 'Number copied' }] });
  }
  return JSON.stringify({ actions: [] });
}
