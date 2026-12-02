'use strict';
// What mautrix-signal (v0.2611.0, pkg/msgconv) adds to a message:
//   fi.mau.signal.contact      the shared contact (a Signal DataMessage.Contact: name{givenName, familyName,
//                              nickname...}, number[{value,label}], email[{value,label}], organization)
//   fi.mau.signal.payment      a payment (the bridge does not convert it: the text says so)
//   fi.mau.signal.gift_badge   a gift badge (not converted either)
//   fi.mau.signal.stickerpack  {pack_id, pack_key} of a sticker pack that was shared
//   fi.mau.signal.poll         {question, allow_multiple, options} (the poll itself is drawn by the generic plugin)
// Calls, disappearing timers and view-once media (com.beeper.*) are drawn by the generic plugin.

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function nameOf(c) {
  var n = c.name || {};
  var parts = [n.prefix, n.givenName, n.middleName, n.familyName, n.suffix].filter(function (p) { return p; });
  var full = parts.join(' ');
  return full || n.nickname || (c.nickname && c.nickname.username) || c.organization || 'Contact';
}

function values(list) {
  var out = [];
  for (var i = 0; list && i < list.length && i < 5; i++) if (list[i] && list[i].value) out.push(String(list[i].value));
  return out;
}

// The text of a payment note, wherever the protobuf's oneof put it.
function noteOf(o, depth) {
  if (!o || typeof o !== 'object' || depth > 4) return '';
  if (typeof o.note === 'string') return o.note;
  for (var k in o) { var v = noteOf(o[k], depth + 1); if (v) return v; }
  return '';
}

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [] };

  var c = n['fi.mau.signal.contact'];
  if (c) {
    var phones = values(c.number), emails = values(c.email);
    var lines = emails.slice();
    if (c.organization && nameOf(c) !== c.organization) lines.unshift(String(c.organization));
    out.body = {
      type: 'ChatCard',
      props: {
        icon: 'contact_page',
        title: nameOf(c),
        subtitle: phones[0] || '',
        lines: lines.concat(phones.slice(1)),
        actions: phones.length ? [{ id: 'copy_phone', label: 'Copy number' }] : []
      },
      events: { action: 'contact_action' }
    };
  }

  var pay = n['fi.mau.signal.payment'];
  if (pay) {
    var note = noteOf(pay, 0);
    out.above.push(tag(note ? 'Payment: ' + note : 'Payment', 'payments', 'warn'));
    out.below.push(tag('Open Signal to see or answer a payment', 'touch_app', 'muted'));
  }
  if (n['fi.mau.signal.gift_badge']) {
    out.above.push(tag('Gift badge', 'card_giftcard', 'warn'));
    out.below.push(tag('Open Signal to see a gift badge', 'touch_app', 'muted'));
  }

  var pack = n['fi.mau.signal.stickerpack'];
  if (pack && pack.pack_id && pack.pack_key) {
    out.body = {
      type: 'ChatCard',
      props: { icon: 'sticker', title: 'Sticker pack', subtitle: 'Signal', lines: [], actions: [{ id: 'open_pack', label: 'Add in Signal' }] },
      events: { action: 'pack_action' }
    };
  }

  if (n['fi.mau.signal.poll'] && n['fi.mau.signal.poll'].allow_multiple) out.below.push(tag('You can choose more than one', 'checklist', 'muted'));

  if (!out.body && !out.above.length && !out.below.length) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  var n = ((input.message || {}).native || {});
  var id = input.data && input.data.id;
  if (input.handler === 'contact_action' && id === 'copy_phone') {
    var nums = values((n['fi.mau.signal.contact'] || {}).number);
    if (nums.length) return JSON.stringify({ actions: [{ type: 'copy', text: nums[0], toast: 'Number copied' }] });
  }
  if (input.handler === 'pack_action' && id === 'open_pack') {
    var p = n['fi.mau.signal.stickerpack'] || {};
    if (/^[0-9a-f]+$/.test(String(p.pack_id)) && /^[0-9a-f]+$/.test(String(p.pack_key))) {
      return JSON.stringify({ actions: [{ type: 'open_url', url: 'https://signal.art/addstickers/#pack_id=' + p.pack_id + '&pack_key=' + p.pack_key }] });
    }
  }
  return JSON.stringify({ actions: [] });
}
