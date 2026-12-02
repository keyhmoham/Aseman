import 'package:aseman/src/features/bridges/reply_blocks.dart';
import 'package:aseman/src/features/files/presentation/html_preview/html_lock.dart';
import 'package:flutter_test/flutter_test.dart';

const _card = '{"version":"decillion.surface/v1","title":"Invoice","root":{"c":"Card","p":{"title":"Invoice 7","content":"Due Friday"}}}';

void main() {
  group('an agent reply, read', () {
    test('plain markdown is one text part', () {
      final r = parseAgentReply('## Summary\n\n- one\n- two');
      expect(r.surface, isNull);
      expect(r.parts, hasLength(1));
      expect((r.parts.single as TextPart).text, contains('## Summary'));
    });

    test('an AG-UI card is a surface, and its caption stays text', () {
      final r = parseAgentReply('Here you go\n\n```agui\n$_card\n```');
      expect(r.surface, isNotNull);
      expect(r.surface!.title, 'Invoice');
      expect((r.parts.single as TextPart).text, 'Here you go');
    });

    test('a card still being written is pending, never shown as JSON', () {
      final r = parseAgentReply('Working on it\n\n```agui\n{"root":{"c":"Ca');
      expect(r.surface, isNull);
      expect(r.pendingSurface, isTrue);
      expect(r.parts.map((p) => p is TextPart ? p.text : '').join(), 'Working on it');
    });

    test('the offered answers are read off the last line and not left in the text', () {
      final r = parseAgentReply('Shall I?\n<replies>Yes | No | Later | Never</replies>');
      expect(r.replies, ['Yes', 'No', 'Later'], reason: 'at most three');
      expect((r.parts.single as TextPart).text, 'Shall I?');
    });

    test('a web page and an Elpian program are parts of their own, in order, with text around them', () {
      final r = parseAgentReply('Before\n```html\n<h1>Hi</h1>\n```\nBetween\n```elpian\nreturn {type:"Text"};\n```\nAfter');
      expect(r.parts.map((p) => p.runtimeType).toList(), [TextPart, HtmlPart, TextPart, ElpianPart, TextPart]);
      expect((r.parts[1] as HtmlPart).code, '<h1>Hi</h1>');
      expect((r.parts[3] as ElpianPart).code, 'return {type:"Text"};');
    });

    test('other code stays inside the text, closed or still being written', () {
      final r = parseAgentReply('See:\n```python\nprint("```html")\n```');
      expect(r.parts, hasLength(1), reason: 'a fence of another language is not split, and one inside it is not a block');
      final open = parseAgentReply('See:\n```python\nx = 1');
      expect(open.parts, hasLength(1));
      expect((open.parts.single as TextPart).text, contains('x = 1'));
    });

    test('a web page still being written is pending: half a page is not run', () {
      final r = parseAgentReply('Look:\n```html\n<div>par');
      expect(r.parts.last, isA<PendingPart>());
      expect(r.parts.whereType<HtmlPart>(), isEmpty);
    });

    test('an empty block is dropped', () {
      expect(parseAgentReply('```html\n\n```').parts, isEmpty);
    });
  });

  group('what leaves a reply as text (copy, draft, Send as me)', () {
    test('the words only: no card of JSON, no offered-answers line, no Elpian program', () {
      const reply = 'Dana wants it today.\n\n```agui\n$_card\n```\n\n```elpian\nreturn 1;\n```\n<replies>Yes | No</replies>';
      final text = agentReplyText(reply);
      expect(text, 'Dana wants it today.');
      expect(text, isNot(contains('agui')));
      expect(text, isNot(contains('decillion.surface')));
      expect(text, isNot(contains('replies')));
      expect(text, isNot(contains('elpian')));
    });

    test('a web page is kept as the code it is, other code is untouched', () {
      final text = agentReplyText('A page:\n```html\n<b>x</b>\n```\nand\n```python\nprint(1)\n```');
      expect(text, contains('```html\n<b>x</b>\n```'));
      expect(text, contains('```python\nprint(1)\n```'));
    });

    test('a reply that is only a card has nothing to send', () {
      expect(agentReplyText('```agui\n$_card\n```'), isEmpty);
    });

    test('a plain answer is returned as written', () {
      expect(agentReplyText('Dana wants the invoice today.'), 'Dana wants the invoice today.');
    });
  });

  group('a page an agent wrote cannot reach the network', () {
    test('the policy comes first and denies everything but inline script and style', () {
      final h = lockedHtml('<h1>x</h1>');
      expect(h, startsWith('<meta http-equiv="Content-Security-Policy"'));
      expect(h, contains("default-src 'none'"));
      expect(h, contains("form-action 'none'"));
      expect(h, contains("base-uri 'none'"));
      expect(h, isNot(contains('connect-src')), reason: 'connect falls back to default-src: none');
      expect(h, endsWith('<h1>x</h1>'));
    });

    test('a doctype stays first, so the page is not drawn in quirks mode', () {
      final h = lockedHtml('<!DOCTYPE html><html><body>x</body></html>');
      expect(h, startsWith('<!DOCTYPE html><meta'));
    });
  });
}
