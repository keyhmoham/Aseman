import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A message's formatted body (Matrix HTML) as text a chat can draw. The HTML comes from
/// another network through a bridge, so it is never rendered as HTML: it is read into a short
/// list of tags the chat knows (bold, italic, underline, strikethrough, code, quotes, lists,
/// links, spoilers), and everything else is dropped. Nothing in it is executed, and nothing
/// is fetched: an image tag is not drawn.

/// Longest body that is read; the rest is cut.
const int maxHtmlChars = 20000;
const int _maxDepth = 40;

/// Elements dropped with everything inside them.
const _dropWithContent = {'script', 'style', 'iframe', 'object', 'embed', 'template', 'noscript', 'svg', 'math', 'mx-reply', 'head', 'title'};

/// One run of text with the styles it was written with.
class HtmlRun {
  const HtmlRun(this.text, {this.bold = false, this.italic = false, this.underline = false, this.strike = false, this.code = false, this.link, this.spoiler = false, this.quote = false});
  final String text;
  final bool bold, italic, underline, strike, code, spoiler, quote;
  final Uri? link;

  @override
  String toString() => 'HtmlRun($text${bold ? ' b' : ''}${italic ? ' i' : ''}${code ? ' code' : ''}${link != null ? ' ->$link' : ''}${spoiler ? ' spoiler' : ''})';
}

/// Whether a link may be opened by the app. Anything else is shown as plain text.
bool safeLink(Uri? u) => u != null && u.host.isNotEmpty && (u.scheme == 'https' || u.scheme == 'http') || u != null && (u.scheme == 'mailto' && u.path.isNotEmpty);

class _Style {
  const _Style({this.bold = false, this.italic = false, this.underline = false, this.strike = false, this.code = false, this.link, this.spoiler = false, this.quote = false});
  final bool bold, italic, underline, strike, code, spoiler, quote;
  final Uri? link;
  _Style copy({bool? bold, bool? italic, bool? underline, bool? strike, bool? code, Uri? link, bool? spoiler, bool? quote}) => _Style(
        bold: bold ?? this.bold,
        italic: italic ?? this.italic,
        underline: underline ?? this.underline,
        strike: strike ?? this.strike,
        code: code ?? this.code,
        link: link ?? this.link,
        spoiler: spoiler ?? this.spoiler,
        quote: quote ?? this.quote,
      );
}

/// Reads [html] into runs of styled text, with newlines where blocks end.
List<HtmlRun> parseHtml(String html) {
  if (html.length > maxHtmlChars) html = html.substring(0, maxHtmlChars);
  final runs = <HtmlRun>[];
  void text(String t, _Style s) {
    if (t.isEmpty) return;
    runs.add(HtmlRun(t, bold: s.bold, italic: s.italic, underline: s.underline, strike: s.strike, code: s.code, link: s.link, spoiler: s.spoiler, quote: s.quote));
  }

  void newline(_Style s) {
    // One blank line at most, and none at the start.
    if (runs.isEmpty) return;
    final last = runs.last.text;
    if (last.endsWith('\n\n')) return;
    runs.add(HtmlRun(last.endsWith('\n') ? '\n' : '\n', quote: s.quote));
  }

  final stack = <(String, _Style, bool)>[]; // tag, the style outside it, whether it was a list's ordered flag
  var style = const _Style();
  var skip = 0; // inside a dropped element
  String? skipTag;
  final listCounters = <int>[];
  final listOrdered = <bool>[];
  var preDepth = 0;
  var i = 0;
  while (i < html.length) {
    final lt = html.indexOf('<', i);
    if (lt < 0 || lt > i) {
      final chunk = html.substring(i, lt < 0 ? html.length : lt);
      if (skip == 0) {
        var t = _decode(chunk);
        if (preDepth == 0) t = t.replaceAll(RegExp(r'[ \t\r\n]+'), ' ');
        if (preDepth == 0 && (runs.isEmpty || runs.last.text.endsWith('\n'))) t = t.trimLeft();
        text(t, style);
      }
      if (lt < 0) break;
      i = lt;
    }
    if (html.startsWith('<!--', i)) {
      final end = html.indexOf('-->', i + 4);
      i = end < 0 ? html.length : end + 3;
      continue;
    }
    final gt = html.indexOf('>', i);
    if (gt < 0) {
      // A tag cut off by the end (or by the size limit) is dropped; a "<" that is only a
      // less-than sign ("1 < 2") is text.
      final next = i + 1 < html.length ? html[i + 1] : '';
      final looksLikeTag = RegExp(r'[A-Za-z/!]').hasMatch(next);
      if (skip == 0 && !looksLikeTag) text(_decode(html.substring(i)), style);
      break;
    }
    var raw = html.substring(i + 1, gt).trim();
    i = gt + 1;
    if (raw.isEmpty) continue;
    final closing = raw.startsWith('/');
    if (closing) raw = raw.substring(1).trim();
    final selfClosing = raw.endsWith('/');
    final nameEnd = raw.indexOf(RegExp(r'[\s/]'));
    final name = (nameEnd < 0 ? raw : raw.substring(0, nameEnd)).toLowerCase();
    final attrs = nameEnd < 0 ? '' : raw.substring(nameEnd);

    if (skip > 0) {
      if (name == skipTag) {
        if (closing) {
          skip--;
        } else if (!selfClosing) {
          skip++;
        }
      }
      continue;
    }

    if (closing) {
      // Close the nearest matching tag, and what was opened inside it.
      final at = stack.lastIndexWhere((e) => e.$1 == name);
      if (at < 0) continue;
      while (stack.length > at) {
        final e = stack.removeLast();
        style = e.$2;
        if (e.$1 == 'pre') preDepth = preDepth > 0 ? preDepth - 1 : 0;
        if (e.$1 == 'ul' || e.$1 == 'ol') {
          if (listCounters.isNotEmpty) {
            listCounters.removeLast();
            listOrdered.removeLast();
          }
        }
      }
      if (const {'p', 'div', 'blockquote', 'pre', 'li', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'ul', 'ol'}.contains(name)) newline(style);
      continue;
    }

    if (_dropWithContent.contains(name)) {
      if (!selfClosing) {
        skip = 1;
        skipTag = name;
      }
      continue;
    }
    if (name == 'br') {
      runs.add(HtmlRun('\n', quote: style.quote));
      continue;
    }
    if (name == 'img' || name == 'hr' || name == 'input') continue;

    final outside = style;
    if (stack.length >= _maxDepth) continue;
    switch (name) {
      case 'b' || 'strong':
        style = style.copy(bold: true);
      case 'i' || 'em':
        style = style.copy(italic: true);
      case 'u' || 'ins':
        style = style.copy(underline: true);
      case 's' || 'del' || 'strike':
        style = style.copy(strike: true);
      case 'code':
        style = style.copy(code: true);
      case 'pre':
        newline(style);
        preDepth++;
        style = style.copy(code: true);
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        newline(style);
        style = style.copy(bold: true);
      case 'p' || 'div':
        newline(style);
      case 'blockquote':
        newline(style);
        style = style.copy(quote: true, italic: true);
      case 'ul':
        newline(style);
        listCounters.add(0);
        listOrdered.add(false);
      case 'ol':
        newline(style);
        var start = 0;
        final m = RegExp(r'start\s*=\s*"?(\d+)').firstMatch(attrs);
        if (m != null) start = (int.tryParse(m.group(1)!) ?? 1) - 1;
        listCounters.add(start);
        listOrdered.add(true);
      case 'li':
        newline(style);
        if (listCounters.isNotEmpty) {
          listCounters[listCounters.length - 1]++;
          text(listOrdered.last ? '${listCounters.last}. ' : '• ', style);
        } else {
          text('• ', style);
        }
      case 'a':
        final href = RegExp(r'''href\s*=\s*(?:"([^"]*)"|'([^']*)')''', caseSensitive: false).firstMatch(attrs);
        final uri = Uri.tryParse(_decode(href?.group(1) ?? href?.group(2) ?? '').trim());
        if (safeLink(uri)) style = style.copy(link: uri, underline: true);
      case 'span':
        if (RegExp(r'data-mx-spoiler', caseSensitive: false).hasMatch(attrs)) style = style.copy(spoiler: true);
      default:
        break; // an unknown tag is unwrapped: its text stays
    }
    if (!selfClosing) stack.add((name, outside, false));
  }
  // Trim the end.
  while (runs.isNotEmpty && runs.last.text.trim().isEmpty && !runs.last.code) {
    runs.removeLast();
  }
  if (runs.isNotEmpty) {
    final l = runs.last;
    runs[runs.length - 1] = HtmlRun(l.text.trimRight(), bold: l.bold, italic: l.italic, underline: l.underline, strike: l.strike, code: l.code, link: l.link, spoiler: l.spoiler, quote: l.quote);
  }
  return runs;
}

String _decode(String s) {
  if (!s.contains('&')) return s;
  return s.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);'), (m) {
    final e = m.group(1)!;
    if (e.startsWith('#x')) return _cp(int.tryParse(e.substring(2), radix: 16)) ?? m.group(0)!;
    if (e.startsWith('#')) return _cp(int.tryParse(e.substring(1))) ?? m.group(0)!;
    return switch (e) {
      'amp' => '&',
      'lt' => '<',
      'gt' => '>',
      'quot' => '"',
      'apos' => "'",
      'nbsp' => ' ',
      _ => m.group(0)!,
    };
  });
}

String? _cp(int? v) => v == null || v < 32 && v != 10 && v != 9 || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF) ? null : String.fromCharCode(v);

/// A plain-text body as runs, with web addresses made links.
List<HtmlRun> parsePlain(String body) {
  if (body.length > maxHtmlChars) body = body.substring(0, maxHtmlChars);
  final runs = <HtmlRun>[];
  final re = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);
  var at = 0;
  for (final m in re.allMatches(body)) {
    var url = m.group(0)!;
    var trailing = '';
    // Punctuation that ends a sentence is not part of the address.
    while (url.isNotEmpty && '.,;:!?)]}\'"'.contains(url[url.length - 1])) {
      trailing = url[url.length - 1] + trailing;
      url = url.substring(0, url.length - 1);
    }
    final uri = Uri.tryParse(url);
    if (m.start > at) runs.add(HtmlRun(body.substring(at, m.start)));
    if (safeLink(uri)) {
      runs.add(HtmlRun(url, link: uri, underline: true));
    } else {
      runs.add(HtmlRun(url));
    }
    if (trailing.isNotEmpty) runs.add(HtmlRun(trailing));
    at = m.end;
  }
  if (at < body.length) runs.add(HtmlRun(body.substring(at)));
  return runs;
}

/// A message body, drawn: its formatted text when it has some, else its plain text with
/// links. Spoilers are hidden until tapped. A link opens through [onOpenLink] (the app's own
/// handler), only when it is http(s) or mailto.
class RichMessageText extends StatefulWidget {
  const RichMessageText({super.key, required this.body, this.html = '', required this.style, this.linkColor, this.onOpenLink});
  final String body;
  final String html;
  final TextStyle style;
  final Color? linkColor;
  final void Function(Uri url)? onOpenLink;

  @override
  State<RichMessageText> createState() => _RichMessageTextState();
}

class _RichMessageTextState extends State<RichMessageText> {
  final _recognizers = <GestureRecognizer>[];
  final _revealed = <int>{};

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    final runs = widget.html.isNotEmpty ? parseHtml(widget.html) : parsePlain(widget.body);
    final base = widget.style;
    final link = widget.linkColor ?? Theme.of(context).colorScheme.primary;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final mono = base.copyWith(fontFamily: 'monospace', fontSize: (base.fontSize ?? 15) * .92, backgroundColor: base.color?.withValues(alpha: .10));
    final spans = <InlineSpan>[];
    for (var n = 0; n < runs.length; n++) {
      final r = runs[n];
      var s = r.code ? mono : base;
      if (r.bold) s = s.copyWith(fontWeight: FontWeight.w700);
      if (r.italic) s = s.copyWith(fontStyle: FontStyle.italic);
      final decorations = [if (r.underline) TextDecoration.underline, if (r.strike) TextDecoration.lineThrough];
      if (decorations.isNotEmpty) s = s.copyWith(decoration: TextDecoration.combine(decorations));
      if (r.quote) s = s.copyWith(color: muted);
      GestureRecognizer? tap;
      if (r.link != null) {
        s = s.copyWith(color: link);
        final uri = r.link!;
        tap = TapGestureRecognizer()..onTap = () => widget.onOpenLink?.call(uri);
      }
      if (r.spoiler && !_revealed.contains(n)) {
        final hidden = s.copyWith(color: Colors.transparent, backgroundColor: base.color?.withValues(alpha: .35), decoration: TextDecoration.none);
        tap = TapGestureRecognizer()..onTap = () => setState(() => _revealed.add(n));
        _recognizers.add(tap);
        spans.add(TextSpan(text: r.text, style: hidden, recognizer: tap));
        continue;
      }
      if (tap != null) _recognizers.add(tap);
      spans.add(TextSpan(text: r.quote && (n == 0 || runs[n - 1].text.endsWith('\n')) ? '│ ${r.text}' : r.text, style: s, recognizer: tap));
    }
    return Text.rich(TextSpan(children: spans, style: base), softWrap: true);
  }
}
