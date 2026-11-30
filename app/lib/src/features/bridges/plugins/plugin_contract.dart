import 'dart:convert';

import '../../../data/models/messenger.dart';

/// What a messenger plugin may hand the app, and the checks every value passes before
/// the app uses it. A plugin is a third party's code in a sandbox: what it returns is
/// untrusted input, drawn only as the app's own widgets and acted on only through the
/// short list of actions below, each needing a capability its manifest asked for.

/// Limits on one returned tree: a plugin cannot make the app build a huge view.
const int maxPluginNodes = 160;
const int maxPluginDepth = 10;
const int maxPluginBytes = 64 * 1024;

/// Hints about the message's own media (a spoiler is blurred until tapped, a video note is round).
class PluginMediaHint {
  const PluginMediaHint({this.spoiler = false, this.circle = false});
  final bool spoiler;
  final bool circle;
}

/// What a plugin adds to a message, in three places: [above] the text (labels), [body]
/// (replaces the text: a poll, a card) and [below] (previews, notes).
class PluginSlots {
  const PluginSlots({this.above = const [], this.body, this.below = const [], this.media});
  final List<Map<String, dynamic>> above;
  final Map<String, dynamic>? body;
  final List<Map<String, dynamic>> below;
  final PluginMediaHint? media;

  bool get isEmpty => above.isEmpty && body == null && below.isEmpty && media == null;

  /// [network]'s result over this one (the generic plugin's): its body replaces this body,
  /// its labels and notes come after, its media hint wins.
  PluginSlots over(PluginSlots? network) {
    if (network == null) return this;
    return PluginSlots(
      above: [...above, ...network.above],
      body: network.body ?? body,
      below: [...below, ...network.below],
      media: network.media ?? media,
    );
  }

  /// Reads a plugin's answer. Null when there is nothing, and null (not an error) when the
  /// answer is not in the contract: a plugin that misbehaves draws nothing.
  static PluginSlots? parse(Object? raw) {
    if (raw is! Map) return null;
    var nodes = 0;
    bool ok(Object? n, int depth) {
      if (n is! Map || depth > maxPluginDepth || ++nodes > maxPluginNodes) return false;
      if (n['type'] is! String) return false;
      final kids = n['children'];
      if (kids != null) {
        if (kids is! List) return false;
        for (final k in kids) {
          if (k is Map && !ok(k, depth + 1)) return false;
        }
      }
      return true;
    }

    List<Map<String, dynamic>>? list(Object? v) {
      if (v == null) return const [];
      if (v is! List) return null;
      final out = <Map<String, dynamic>>[];
      for (final n in v) {
        if (!ok(n, 1)) return null;
        out.add((n as Map).cast<String, dynamic>());
      }
      return out;
    }

    final above = list(raw['above']);
    final below = list(raw['below']);
    if (above == null || below == null) return null;
    Map<String, dynamic>? body;
    if (raw['body'] != null) {
      if (!ok(raw['body'], 1)) return null;
      body = (raw['body'] as Map).cast<String, dynamic>();
    }
    PluginMediaHint? media;
    final m = raw['media'];
    if (m is Map) {
      media = PluginMediaHint(spoiler: m['spoiler'] == true, circle: m['shape'] == 'circle');
    }
    final slots = PluginSlots(above: above, body: body, below: below, media: media);
    return slots.isEmpty ? null : slots;
  }
}

/// One thing a plugin asks the app to do for a person who tapped something it drew.
sealed class PluginAction {
  const PluginAction();

  /// The capability a plugin's manifest must have asked for to do it.
  String get capability;
}

class PluginVote extends PluginAction {
  const PluginVote(this.poll, this.answers);
  final String poll;
  final List<String> answers;
  @override
  String get capability => 'messenger.vote';
}

class PluginOpenUrl extends PluginAction {
  const PluginOpenUrl(this.url);
  final Uri url;
  @override
  String get capability => 'messenger.open_url';
}

class PluginCopy extends PluginAction {
  const PluginCopy(this.text, this.toast);
  final String text;
  final String toast;
  @override
  String get capability => 'messenger.copy';
}

/// Opens one of the app's own dialogs (a poll form). Never a dialog of the plugin's making.
class PluginDialog extends PluginAction {
  const PluginDialog(this.kind);
  final String kind;
  @override
  String get capability => 'messenger.composer';
}

class PluginReact extends PluginAction {
  const PluginReact(this.message, this.key);
  final String message;
  final String key;
  @override
  String get capability => 'messenger.react';
}

const _dialogKinds = {'poll'};

/// Reads a plugin's `{actions: [...]}`. An action that is not in the list, or whose
/// values are not what it needs, is dropped. A link must be http(s): a plugin cannot make
/// the app open a file, a phone call or another app's scheme.
List<PluginAction> parseActions(Object? raw) {
  if (raw is! Map || raw['actions'] is! List) return const [];
  final out = <PluginAction>[];
  for (final a in raw['actions'] as List) {
    if (a is! Map) continue;
    switch (a['type']) {
      case 'vote':
        final answers = a['answers'];
        if (a['poll'] is String && answers is List && answers.every((x) => x is String) && answers.length <= 20) {
          out.add(PluginVote(a['poll'] as String, answers.cast<String>()));
        }
      case 'open_url':
        final u = Uri.tryParse('${a['url']}');
        if (u != null && (u.scheme == 'https' || u.scheme == 'http') && u.host.isNotEmpty) out.add(PluginOpenUrl(u));
      case 'copy':
        if (a['text'] is String && (a['text'] as String).length <= 2000) {
          out.add(PluginCopy(a['text'] as String, a['toast'] is String ? a['toast'] as String : ''));
        }
      case 'dialog':
        if (_dialogKinds.contains(a['kind'])) out.add(PluginDialog(a['kind'] as String));
      case 'react':
        if (a['message'] is String && a['key'] is String && (a['key'] as String).length <= 32) {
          out.add(PluginReact(a['message'] as String, a['key'] as String));
        }
    }
  }
  return out;
}

/// An entry a plugin adds to the attach menu.
class ComposerEntry {
  const ComposerEntry({required this.id, required this.label, required this.icon, required this.action});
  final String id;
  final String label;
  final String icon;
  final PluginAction action;
}

List<ComposerEntry> parseComposerEntries(Object? raw) {
  if (raw is! List) return const [];
  final out = <ComposerEntry>[];
  for (final e in raw) {
    if (e is! Map || e['id'] is! String || e['label'] is! String || e['action'] is! Map) continue;
    final actions = parseActions({'actions': [e['action']]});
    if (actions.isEmpty) continue;
    out.add(ComposerEntry(id: e['id'] as String, label: e['label'] as String, icon: '${e['icon'] ?? ''}', action: actions.first));
  }
  return out;
}

// ── what a plugin is told ───────────────────────────────────────────────────

/// A message in the shape the gateway sends it (and the plugins are written against).
Map<String, dynamic> messageForPlugin(BridgedMessage m) => {
      'id': m.id,
      'chat_id': m.chatId,
      'sender': {'id': m.sender.id, 'name': m.sender.name, 'me': m.sender.me},
      'kind': m.kind,
      'body': m.body,
      if (m.html.isNotEmpty) 'html': m.html,
      'ts': m.ts,
      if (m.replyTo.isNotEmpty) 'reply_to': m.replyTo,
      if (m.edited) 'edited': true,
      if (m.redacted) 'redacted': true,
      if (m.location.isNotEmpty) 'location': m.location,
      if (m.poll != null) 'poll': m.poll!.toJson(),
      if (m.native.isNotEmpty) 'native': m.native,
    };

/// The chat a message is in, with what its bridge says it takes.
Map<String, dynamic> chatForPlugin(BridgedChat c) => {
      'id': c.id,
      'title': c.title,
      'kind': c.kind,
      'network': c.platform,
      'caps': {
        'poll': c.caps.poll,
        'location': c.caps.location,
        'reaction': c.caps.reaction,
        'reply': c.caps.reply,
        'edit': c.caps.edit,
        'delete': c.caps.delete,
        'files': c.caps.files,
        'poll_max_options': c.caps.pollMaxOptions,
        'reaction_limit': c.caps.reactionLimit,
      },
    };

/// A plugin's answer is JSON text. An engine's own error text (a thrown error is returned as
/// a string) is not JSON and is not an answer.
Object? decodePluginAnswer(String text) {
  final t = text.trim();
  if (t.isEmpty || t.length > maxPluginBytes) return null;
  try {
    return jsonDecode(t);
  } catch (_) {
    return null;
  }
}
