import 'package:aseman/src/features/bridges/chat/html_text.dart';
import 'package:flutter_test/flutter_test.dart';

String plain(List<HtmlRun> r) => r.map((e) => e.text).join();

void main() {
  group('parseHtml', () {
    test('bold, italic, code, strike keep their style and the text', () {
      final r = parseHtml('a <b>bold</b> <i>it</i> <code>x=1</code> <del>gone</del>');
      expect(plain(r), 'a bold it x=1 gone');
      expect(r.firstWhere((e) => e.text == 'bold').bold, isTrue);
      expect(r.firstWhere((e) => e.text == 'it').italic, isTrue);
      expect(r.firstWhere((e) => e.text == 'x=1').code, isTrue);
      expect(r.firstWhere((e) => e.text == 'gone').strike, isTrue);
    });

    test('nested tags combine and close in order', () {
      final r = parseHtml('<b>a<i>b</i>c</b>d');
      expect(r.map((e) => (e.text, e.bold, e.italic)).toList(), [('a', true, false), ('b', true, true), ('c', true, false), ('d', false, false)]);
    });

    test('scripts, styles, iframes and reply fallbacks are dropped WITH their content', () {
      final r = parseHtml('hi<script>alert(1)</script><style>p{}</style><iframe src="x">frame</iframe><mx-reply>quoted</mx-reply> there');
      expect(plain(r), 'hi there');
    });

    test('an image is not drawn and nothing is fetched', () {
      expect(plain(parseHtml('a<img src="https://evil.test/x.png" alt="p">b')), 'ab');
    });

    test('links: http(s) and mailto are kept; javascript:, data:, file: and tel: are plain text', () {
      final r = parseHtml('<a href="https://a.test/x?y=1&amp;z=2">ok</a> <a href="javascript:alert(1)">bad</a> <a href="data:text/html,x">d</a> <a href="mailto:a@b.test">m</a> <a href="tel:+1">t</a>');
      expect(r.firstWhere((e) => e.text == 'ok').link.toString(), 'https://a.test/x?y=1&z=2');
      for (final t in ['bad', 'd', 't']) {
        expect(r.firstWhere((e) => e.text == t).link, isNull, reason: t);
      }
      expect(r.firstWhere((e) => e.text == 'm').link?.scheme, 'mailto');
    });

    test('an event handler or style attribute has no effect', () {
      final r = parseHtml('<span onclick="x()" style="color:red">t</span><b onmouseover="y()">u</b>');
      expect(plain(r), 'tu');
      expect(r.every((e) => e.link == null), isTrue);
    });

    test('Matrix spoilers are marked', () {
      final r = parseHtml('x <span data-mx-spoiler>secret</span>');
      expect(r.firstWhere((e) => e.text == 'secret').spoiler, isTrue);
    });

    test('lists get bullets and numbers; paragraphs and breaks become newlines', () {
      final r = parseHtml('<p>Q</p><ol><li>one</li><li>two</li></ol><ul><li>x</li></ul>a<br>b');
      final t = plain(r);
      expect(t, contains('1. one'));
      expect(t, contains('2. two'));
      expect(t, contains('• x'));
      expect(t, contains('a\nb'));
    });

    test('an ordered list can start elsewhere', () {
      expect(plain(parseHtml('<ol start="3"><li>c</li></ol>')), contains('3. c'));
    });

    test('block quotes are marked as quotes', () {
      final r = parseHtml('<blockquote>said</blockquote>after');
      expect(r.firstWhere((e) => e.text.contains('said')).quote, isTrue);
      expect(r.firstWhere((e) => e.text.contains('after')).quote, isFalse);
    });

    test('entities are decoded once; broken or unknown ones stay as they are', () {
      expect(plain(parseHtml('a &amp; b &lt;c&gt; &#65;&#x42; &bogus; &amp;lt;')), 'a & b <c> AB &bogus; &lt;');
    });

    test('a "<" that never closes is text, not a crash', () {
      expect(plain(parseHtml('1 < 2 and <b')), contains('1'));
      expect(() => parseHtml('<<<>>><b><i></b></i></p></p>'), returnsNormally);
    });

    test('code blocks keep their whitespace', () {
      expect(plain(parseHtml('<pre><code>a\n  b</code></pre>')), contains('a\n  b'));
    });

    test('depth and size are bounded', () {
      final deep = '<b>' * 5000 + 'x' + '</b>' * 5000;
      expect(plain(parseHtml(deep)), 'x');
      final huge = 'a' * (maxHtmlChars * 3);
      expect(plain(parseHtml(huge)).length, lessThanOrEqualTo(maxHtmlChars));
    });

    test('whitespace between tags collapses like HTML', () {
      expect(plain(parseHtml('<p>a\n   b</p>')), 'a b');
    });
  });

  group('parsePlain', () {
    test('web addresses become links, trailing punctuation does not', () {
      final r = parsePlain('see https://a.test/x, and (https://b.test).');
      final links = r.where((e) => e.link != null).toList();
      expect(links.map((e) => e.text), ['https://a.test/x', 'https://b.test']);
      expect(plain(r), 'see https://a.test/x, and (https://b.test).');
    });

    test('no address, no link', () {
      expect(parsePlain('hello').single.link, isNull);
    });
  });
}
