import 'package:aseman/src/features/bridges/chat/message_text.dart';
import 'package:aseman/src/features/search_feed/presentation/rich_post_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('when a message from a network is drawn as markdown', () {
    test('a code block, a heading, a table or a list of two or more', () {
      expect(bodyHasMarkdownBlocks('look\n```py\nprint(1)\n```'), isTrue);
      expect(bodyHasMarkdownBlocks('## Plan\nfirst'), isTrue);
      expect(bodyHasMarkdownBlocks('| a | b |\n|---|---|\n| 1 | 2 |'), isTrue);
      expect(bodyHasMarkdownBlocks('- one\n- two'), isTrue);
      expect(bodyHasMarkdownBlocks('1. one\n2. two'), isTrue);
    });

    test('not for ordinary talk, a single dash, or a network\'s own marks', () {
      expect(bodyHasMarkdownBlocks('see you at 5'), isFalse);
      expect(bodyHasMarkdownBlocks('- ok'), isFalse);
      expect(bodyHasMarkdownBlocks('*bold* and _italic_ in WhatsApp'), isFalse);
      expect(bodyHasMarkdownBlocks('#1 priority'), isFalse);
      expect(bodyHasMarkdownBlocks('> reply fallback'), isFalse);
    });

    test('a fence line that has words with it is not a code block: one stray line must not swallow the message', () {
      expect(bodyHasMarkdownBlocks('```word``` then\n## heading'), isFalse);
      expect(bodyHasMarkdownBlocks('```\nnever closed\n## heading'), isFalse);
    });
  });

  group('markdown someone else wrote is read for formatting only', () {
    List<PostBlock> read(String s) => parseRichMarkdown(s, trusted: false);

    test('a :::image directive is only text, so nothing is fetched', () {
      final b = read(':::image https://evil.test/p.png?d=secret');
      expect(b.map((e) => e.kind), [BlockKind.paragraph]);
      expect(b.any((e) => e.url != null), isFalse);
    });

    test('video, audio, card and post directives are only text too', () {
      for (final d in [':::video https://e.test/v.mp4', ':::audio https://e.test/a.mp3', ':::card user @someone', ':::post {"id":"1","body":"x"}']) {
        expect(read(d).map((e) => e.kind), [BlockKind.paragraph], reason: d);
      }
    });

    test('a line that is only an image or a link to media is a plain line, not a media block', () {
      expect(read('![x](https://e.test/p.png)').map((e) => e.kind), [BlockKind.paragraph]);
      expect(read('[look](https://e.test/p.png)').map((e) => e.kind), [BlockKind.paragraph]);
      final inline = parseInline('see ![alt](https://e.test/p.png) now', trusted: false);
      expect(inline.any((t) => t.kind == InlineKind.image), isFalse);
    });

    test('a link keeps its address only for http, https and mailto', () {
      final t = parseInline('[ok](https://a.test/x) [bad](javascript:alert(1)) [data](data:text/html,x) [m](mailto:a@b.test)', trusted: false);
      final links = t.where((e) => e.kind == InlineKind.link).map((e) => e.href).toList();
      expect(links, ['https://a.test/x', 'mailto:a@b.test']);
    });

    test('a web address written out is a link, without its closing punctuation', () {
      final t = parseInline('go to https://a.test/page, then (https://b.test/x).', trusted: false);
      final links = t.where((e) => e.kind == InlineKind.link).map((e) => e.href).toList();
      expect(links, ['https://a.test/page', 'https://b.test/x']);
      expect(t.map((e) => e.text).join(), 'go to https://a.test/page, then (https://b.test/x).');
    });

    test('code, tables, headings, lists and charts are still drawn', () {
      final kinds = read('# T\n\n- a\n- b\n\n| x | y |\n|---|---|\n| 1 | 2 |\n\n```py\nx=1\n```').map((e) => e.kind).toSet();
      expect(kinds, containsAll([BlockKind.heading, BlockKind.bulletList, BlockKind.table, BlockKind.code]));
    });

    test('the same text from the person\'s own node is still read in full', () {
      expect(parseRichMarkdown(':::image https://e.test/p.png').map((e) => e.kind), [BlockKind.image]);
    });
  });
}
