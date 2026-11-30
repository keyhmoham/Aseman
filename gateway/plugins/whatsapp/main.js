'use strict';
// What mautrix-whatsapp adds to a message (keys read from its source, pkg/msgconv):
//   fi.mau.whatsapp.business_message_type  "template" | "interactive" | "buttons" | "list"
//   fi.mau.whatsapp.source_broadcast_list  the broadcast list a message came through
//   fi.mau.whatsapp.invite                 {jid, code, expiration, inviter, group_name, is_parent_group}
//   fi.mau.whatsapp.poll                   {option_names, selectable_options_count}
//   fi.mau.whatsapp.list_reply / template_button_reply / buttons_response_message

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function whenText(seconds) {
  var s = parseInt(seconds, 10);
  if (!isFinite(s) || s <= 0) return '';
  return new Date(s * 1000).toISOString().replace('T', ' ').slice(0, 16) + ' UTC';
}

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [] };

  var biz = n['fi.mau.whatsapp.business_message_type'];
  if (biz) {
    var names = { template: 'Business message', interactive: 'Business message', buttons: 'Business message with buttons', list: 'Business list' };
    out.above.push(tag(names[biz] || 'Business message', 'storefront', 'info'));
    if (biz === 'buttons' || biz === 'list' || biz === 'template') {
      out.below.push(tag('Use the WhatsApp app to tap its buttons', 'touch_app', 'muted'));
    }
  }
  if (n['fi.mau.whatsapp.source_broadcast_list']) out.above.push(tag('Sent to you through a broadcast list', 'campaign', 'muted'));
  if (n['fi.mau.whatsapp.list_reply'] || n['fi.mau.whatsapp.template_button_reply'] || n['fi.mau.whatsapp.buttons_response_message']) {
    out.above.push(tag('Reply to a business message', 'reply', 'muted'));
  }

  var inv = n['fi.mau.whatsapp.invite'];
  if (inv) {
    var exp = whenText(inv.expiration);
    out.body = {
      type: 'ChatCard',
      props: {
        icon: 'group_add',
        title: inv.is_parent_group ? 'Invitation to a community' : 'Invitation to a group',
        subtitle: inv.group_name || '',
        lines: exp ? ['Expires ' + exp] : [],
        actions: []
      }
    };
  }

  if (m.poll && m.poll.max_selections > 1) {
    out.below.push(tag('Choose up to ' + m.poll.max_selections, 'checklist', 'muted'));
  }
  if (!out.above.length && !out.below.length && !out.body) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  return JSON.stringify({ actions: [] });
}
