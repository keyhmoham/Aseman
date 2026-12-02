'use strict';
// What mautrix-meta (v0.2611.0, pkg/msgconv and pkg/msgconv/igconv) adds to a message:
//   external_url                                  the post or story a message shares
//   com.beeper.meta.full_post_title               the shared post's whole title
//   com.beeper.meta.caption_body_text             the shared post's caption
//   com.beeper.relation_preview_type              "story" | "story_reply" | "story_reaction"
//   com.beeper.relation_snippet                   what an Instagram reply or reaction is to (a story, a post)
//   com.beeper.raw_reply_text / raw_reaction      the reply or reaction text on its own
//   fi.mau.instagram.xma_fetch_status             why a shared post was not loaded ("skip", "unrecognized url"...)
//   com.beeper.unresolved_media                   the shared media was left to be loaded later
//   fi.mau.meta.unsupported_slide_content[_too_long], fi.mau.meta.temporary_unsupported_type, fi.mau.unsupported
//   fi.mau.meta.undecryptable                     (drawn by the generic plugin)
// Calls, disappearing timers and view-once photos are drawn by the generic plugin.

function tag(text, icon, tone) {
  return { type: 'ChatTag', props: { text: text, icon: icon || '', tone: tone || 'info' } };
}

function clip(s, n) {
  s = String(s || '');
  return s.length > n ? s.slice(0, n - 1) + '…' : s;
}

function hostOf(url) {
  var m = /^https?:\/\/([^\/?#]+)/i.exec(String(url || ''));
  return m ? m[1] : '';
}

var STORY = { story: 'Story', story_reply: 'Reply to a story', story_reaction: 'Reaction to a story' };

function renderMessage(input) {
  var m = input.message || {}, n = m.native || {};
  if (m.redacted) return 'null';
  var out = { above: [], body: null, below: [] };

  var kind = n['com.beeper.relation_preview_type'];
  if (kind) out.above.push(tag(STORY[kind] || 'Story', 'story', 'muted'));
  var snippet = n['com.beeper.relation_snippet'];
  if (snippet && !kind) out.above.push(tag(clip(snippet, 120), 'reply', 'muted'));

  var url = n['external_url'];
  var title = n['com.beeper.meta.full_post_title'];
  var caption = n['com.beeper.meta.caption_body_text'];
  if (url && hostOf(url)) {
    out.below.push({
      type: 'ChatCard',
      props: {
        icon: 'share',
        title: clip(title || 'Shared post', 200),
        subtitle: hostOf(url),
        lines: caption ? [clip(caption, 280)] : [],
        actions: [{ id: 'open_post', label: 'Open' }]
      },
      events: { action: 'post_action' }
    });
  } else if (title) {
    out.below.push(tag(clip(title, 200), 'share', 'muted'));
  }

  var status = n['fi.mau.instagram.xma_fetch_status'];
  if (status && (n['com.beeper.unresolved_media'] || status !== 'skip')) {
    out.below.push(tag(status === 'skip' ? 'The shared post is not loaded here. Open it with the link.' : 'The shared post could not be loaded (' + clip(status, 60) + ')', 'image_not_supported', 'muted'));
  }
  if (n['fi.mau.meta.temporary_unsupported_type']) out.above.push(tag('Not supported here yet: ' + clip(n['fi.mau.meta.temporary_unsupported_type'], 80), 'report_gmailerrorred', 'muted'));
  if (n['fi.mau.meta.unsupported_slide_content_too_long']) out.below.push(tag('This carousel is too long to show here', 'report_gmailerrorred', 'muted'));

  if (!out.above.length && !out.below.length) return 'null';
  return JSON.stringify(out);
}

function onAction(input) {
  var n = ((input.message || {}).native || {});
  if (input.handler === 'post_action' && input.data && input.data.id === 'open_post' && hostOf(n['external_url'])) {
    return JSON.stringify({ actions: [{ type: 'open_url', url: n['external_url'] }] });
  }
  return JSON.stringify({ actions: [] });
}
