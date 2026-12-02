'use strict';
// What mautrix-whatsapp (v0.2611.0, pkg/msgconv and pkg/connector) adds to a message:
//   fi.mau.whatsapp.business_message_type   "template" | "interactive" | "buttons" | "list"
//   fi.mau.whatsapp.hydrated_template_id    the business template a message was made from
//   fi.mau.whatsapp.source_broadcast_list   the broadcast list a message came through
//   fi.mau.whatsapp.invite                  {jid, code, expiration, inviter, group_name, is_parent_group}
//   fi.mau.whatsapp.poll                    {option_names, selectable_options_count}
//   fi.mau.whatsapp.list_reply / template_button_reply / buttons_response_message /
//   fi.mau.whatsapp.interactive_response_message   the person's answer to a business message
//   fi.mau.whatsapp.rich_message / non_json_rich_message / rich_response_id   an AI-generated rich response
//   fi.mau.whatsapp.stickerpack             {id, name, description, publisher, animated, lottie}
//   fi.mau.whatsapp.failed_media            the file could not be downloaded (the bridge asks the phone again)
//   fi.mau.whatsapp.unsupported_message_data / fi.mau.whatsapp.undecryptable   drawn by the generic plugin
// Calls, disappearing-message timers, view-once and spoilers are drawn by the generic plugin.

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
  if (n['fi.mau.whatsapp.list_reply'] || n['fi.mau.whatsapp.template_button_reply'] || n['fi.mau.whatsapp.buttons_response_message'] || n['fi.mau.whatsapp.interactive_response_message']) {
    out.above.push(tag('Reply to a business message', 'reply', 'muted'));
  }

  // An answer written by WhatsApp's AI, with its own layout (tables, citations, code) that the
  // bridge flattens to text; the original is kept in the event, and the text is what is shown.
  if (n['fi.mau.whatsapp.rich_message'] || n['fi.mau.whatsapp.non_json_rich_message'] || n['fi.mau.whatsapp.rich_response_id']) {
    out.above.push(tag('AI-generated response', 'auto_awesome', 'info'));
  }

  // The media could not be fetched from WhatsApp (it expired, or the keys were missing). The bridge
  // asks the phone for it on its own; nothing is sent from here.
  if (n['fi.mau.whatsapp.failed_media']) {
    out.above.push(tag('This file could not be downloaded from WhatsApp yet', 'image_not_supported', 'warn'));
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

  var pack = n['fi.mau.whatsapp.stickerpack'];
  if (pack) {
    var lines = [];
    if (pack.description) lines.push(String(pack.description));
    if (pack.animated) lines.push('Animated stickers');
    out.body = {
      type: 'ChatCard',
      props: {
        icon: 'sticker',
        title: pack.name || 'Sticker pack',
        subtitle: pack.publisher ? 'By ' + pack.publisher : '',
        lines: lines,
        actions: pack.id ? [{ id: 'open_pack', label: 'Open in WhatsApp' }] : []
      },
      events: { action: 'pack_action' }
    };
  }

  if (m.poll && m.poll.max_selections > 1) {
    out.below.push(tag('Choose up to ' + m.poll.max_selections, 'checklist', 'muted'));
  }
  if (!out.above.length && !out.below.length && !out.body) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  if (input.handler === 'pack_action' && input.data && input.data.id === 'open_pack') {
    var pack = ((input.message || {}).native || {})['fi.mau.whatsapp.stickerpack'] || {};
    if (pack.id) return JSON.stringify({ actions: [{ type: 'open_url', url: 'https://wa.me/stickerpack/' + encodeURIComponent(String(pack.id)) }] });
  }
  return JSON.stringify({ actions: [] });
}
