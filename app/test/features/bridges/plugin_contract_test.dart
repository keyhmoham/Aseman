import 'package:aseman/src/features/bridges/plugins/plugin_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('what a plugin returns is checked before the app uses it', () {
    test('a well-formed answer is read, in its three places', () {
      final s = PluginSlots.parse(<String, dynamic>{
        'above': <Map<String, dynamic>>[{'type': 'ChatTag', 'props': <String, dynamic>{'text': 'Forwarded'}}],
        'body': <String, dynamic>{'type': 'ChatPoll', 'props': <String, dynamic>{}},
        'below': <Map<String, dynamic>>[{'type': 'ChatLinkPreview', 'props': <String, dynamic>{}}],
        'media': <String, dynamic>{'spoiler': true, 'shape': 'circle'},
      })!;
      expect(s.above, hasLength(1));
      expect(s.body!['type'], 'ChatPoll');
      expect(s.below, hasLength(1));
      expect(s.media!.spoiler, isTrue);
      expect(s.media!.circle, isTrue);
    });

    test('nothing, or nonsense, draws nothing and throws nothing', () {
      for (final bad in <Object?>[null, 'text', 42, <Object?>[], <String, dynamic>{'above': 'x'}, <String, dynamic>{'body': 'x'}, <String, dynamic>{'above': <Object?>[<String, dynamic>{'props': <String, dynamic>{}}]}, <String, dynamic>{'body': <String, dynamic>{'type': 7}}, <String, dynamic>{}]) {
        expect(PluginSlots.parse(bad), isNull, reason: '$bad');
      }
    });

    test('a tree that is too deep or has too many nodes is refused whole', () {
      Map<String, dynamic> nest(int n) => n == 0 ? {'type': 'Text'} : {'type': 'Column', 'children': [nest(n - 1)]};
      expect(PluginSlots.parse({'body': nest(5)}), isNotNull);
      expect(PluginSlots.parse({'body': nest(maxPluginDepth + 2)}), isNull);
      final wide = {'type': 'Column', 'children': [for (var i = 0; i < maxPluginNodes + 5; i++) {'type': 'Text'}]};
      expect(PluginSlots.parse({'body': wide}), isNull);
    });

    test('the network\'s answer goes over the generic one: its body wins, labels and notes add up', () {
      const g = PluginSlots(above: [{'type': 'A'}], body: {'type': 'GenericBody'}, below: [{'type': 'GB'}]);
      const n = PluginSlots(above: [{'type': 'B'}], body: {'type': 'NetworkBody'}, media: PluginMediaHint(spoiler: true));
      final m = g.over(n);
      expect(m.above.map((e) => e['type']), ['A', 'B']);
      expect(m.body!['type'], 'NetworkBody');
      expect(m.below.map((e) => e['type']), ['GB']);
      expect(m.media!.spoiler, isTrue);
      expect(g.over(null), same(g));
      expect(const PluginSlots(body: {'type': 'GenericBody'}).over(const PluginSlots(above: [{'type': 'B'}])).body!['type'], 'GenericBody');
    });
  });

  group('what a plugin may ask the app to do', () {
    test('the known actions are read with their capability', () {
      final a = parseActions({
        'actions': [
          {'type': 'vote', 'poll': r'$p', 'answers': ['a']},
          {'type': 'open_url', 'url': 'https://example.com/x'},
          {'type': 'copy', 'text': '+1555', 'toast': 'Copied'},
          {'type': 'dialog', 'kind': 'poll'},
          {'type': 'react', 'message': r'$m', 'key': '👍'},
        ],
      });
      expect(a.map((x) => x.capability), ['messenger.vote', 'messenger.open_url', 'messenger.copy', 'messenger.composer', 'messenger.react']);
    });

    test('a link must be http(s) with a host: a plugin cannot open a file, a call or another app', () {
      for (final bad in ['file:///etc/passwd', 'tel:+1555', 'intent://x#Intent;end', 'javascript:alert(1)', 'data:text/html,x', 'https://', '/relative', '']) {
        expect(parseActions({'actions': [{'type': 'open_url', 'url': bad}]}), isEmpty, reason: bad);
      }
      expect(parseActions({'actions': [{'type': 'open_url', 'url': 'http://example.com'}]}), hasLength(1));
    });

    test('an action that is not in the list, or has the wrong values, is dropped', () {
      expect(parseActions({'actions': [
        {'type': 'send', 'text': 'hi'},
        {'type': 'delete', 'message': r'$m'},
        {'type': 'vote', 'poll': 5, 'answers': ['a']},
        {'type': 'vote', 'poll': r'$p', 'answers': [1]},
        {'type': 'dialog', 'kind': 'anything-else'},
        {'type': 'copy', 'text': 'x' * 3000},
        'text',
        null,
      ]}), isEmpty);
      expect(parseActions(null), isEmpty);
      expect(parseActions({'actions': 'x'}), isEmpty);
    });

    test('no action sends a message or deletes one: the plugin has no such action to ask for', () {
      const names = {'vote', 'open_url', 'copy', 'dialog', 'react'};
      // Every action type the parser understands (kept in step with parseActions).
      for (final forbidden in ['send', 'send_message', 'delete', 'edit', 'upload', 'login', 'logout', 'http', 'fetch']) {
        expect(names.contains(forbidden), isFalse);
        expect(parseActions({'actions': [{'type': forbidden, 'text': 't', 'message': 'm', 'url': 'https://x.test'}]}), isEmpty, reason: forbidden);
      }
    });

    test('attach-menu entries need a valid action', () {
      final e = parseComposerEntries([
        {'id': 'poll', 'label': 'Poll', 'icon': 'poll', 'action': {'type': 'dialog', 'kind': 'poll'}},
        {'id': 'x', 'label': 'X', 'action': {'type': 'send'}},
        {'id': 'y', 'action': {'type': 'dialog', 'kind': 'poll'}},
      ]);
      expect(e.map((x) => x.id), ['poll']);
    });
  });

  test('an engine\'s error text is not an answer', () {
    expect(decodePluginAnswer('SyntaxError: unexpected token\n    at <input>:1'), isNull);
    expect(decodePluginAnswer(''), isNull);
    expect(decodePluginAnswer('null'), isNull);
    expect(decodePluginAnswer('{"above":[]}'), isA<Map<String, dynamic>>());
    expect(decodePluginAnswer('x' * (maxPluginBytes + 1)), isNull);
  });
}
