'use strict';
// What mautrix-telegram (v0.2611.0, pkg/connector/tomatrix.go, imagepack.go) adds to a message:
//   fi.mau.telegram.contact           {user_id, first_name, last_name, phone_number, vcard}
//   fi.mau.telegram.dice              {emoticon, value}
//   fi.mau.telegram.venue_id          a place (the location's own text is in org.matrix.msc3488.location)
//   fi.mau.telegram.sponsored         a sponsored message
//   fi.mau.telegram.stickerpack       {id, short_name, emoji_pack}
//   fi.mau.telegram.unsupported       the message type is not converted (with fi.mau.telegram.type_id)
//   fi.mau.telegram.unexpected_empty_message
//   info: fi.mau.telegram.spoiler (the media is a spoiler), fi.mau.telegram.round_message (a video note),
//         fi.mau.telegram.live_photo, fi.mau.telegram.gif, fi.mau.telegram.animated_sticker,
//         fi.mau.telegram.force_document (an image sent as a file, uncompressed)
// Calls, per-message profiles (guest chats), view-once and the supergroup-upgrade notice are drawn
// by the generic plugin.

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

  var pack = n['fi.mau.telegram.stickerpack'];
  if (pack) {
    out.body = {
      type: 'ChatCard',
      props: {
        icon: 'sticker',
        title: pack.emoji_pack ? 'Emoji pack' : 'Sticker pack',
        subtitle: pack.short_name || '',
        lines: [],
        actions: pack.short_name ? [{ id: 'open_pack', label: 'Open in Telegram' }] : []
      },
      events: { action: 'pack_action' }
    };
  }

  if (n['fi.mau.telegram.sponsored']) out.above.push(tag('Sponsored', 'campaign', 'warn'));
  if (n['fi.mau.telegram.venue_id']) out.above.push(tag('A place', 'place', 'muted'));
  if (n['fi.mau.telegram.unexpected_empty_message']) out.above.push(tag('Telegram sent an empty message', 'report_gmailerrorred', 'muted'));

  // Flags on the media itself: the host blurs a spoiler until tapped and cuts a video note round.
  if (info['fi.mau.telegram.spoiler'] || n['page.codeberg.everypizza.msc4193.spoiler']) out.media = { spoiler: true };
  if (info['fi.mau.telegram.round_message']) out.media = Object.assign(out.media || {}, { shape: 'circle' });
  if (info['fi.mau.telegram.live_photo']) out.above.push(tag('Live photo', 'motion_photos_on', 'muted'));
  if (info['fi.mau.telegram.gif']) out.above.push(tag('GIF', 'gif', 'muted'));
  if (info['fi.mau.telegram.animated_sticker']) out.above.push(tag('Animated sticker', 'sticker', 'muted'));
  if (n['fi.mau.telegram.force_document']) out.above.push(tag('Sent as a file, not compressed', 'attach_file', 'muted'));

  if (!out.body && !out.above.length && !out.media) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  var n = ((input.message || {}).native || {});
  if (input.handler === 'contact_action' && input.data && input.data.id === 'copy_phone') {
    var c = n['fi.mau.telegram.contact'] || {};
    return JSON.stringify({ actions: [{ type: 'copy', text: '+' + String(c.phone_number || '').replace(/^\+/, ''), toast: 'Number copied' }] });
  }
  if (input.handler === 'pack_action' && input.data && input.data.id === 'open_pack') {
    var p = n['fi.mau.telegram.stickerpack'] || {};
    if (p.short_name) return JSON.stringify({ actions: [{ type: 'open_url', url: 'https://t.me/' + (p.emoji_pack ? 'addemoji/' : 'addstickers/') + encodeURIComponent(String(p.short_name)) }] });
  }
  return JSON.stringify({ actions: [] });
}
