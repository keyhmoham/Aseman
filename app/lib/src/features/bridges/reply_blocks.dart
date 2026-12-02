import '../../agui/agui.dart';

/// What an agent's reply to a question about a chat is made of, read apart from drawing it so
/// that what is shown, what is copied and what can become a draft all come from one reading.
///
/// A reply is extended markdown (the same dialect the node's own chats use), and may carry:
///  * an AG-UI card, a fenced block ```` ```agui ```` of JSON ([AgUiSurface]);
///  * a web page, a fenced block ```` ```html ```` (shown as code, run only when the person taps);
///  * an Elpian program, a fenced block ```` ```elpian ```` (drawn by the Elpian engine);
///  * the answers it offers, a last line `<replies>one | two</replies>`.
/// Everything else is markdown text.

sealed class ReplyPart {
  const ReplyPart();
}

/// Markdown text, drawn by the rich renderer.
class TextPart extends ReplyPart {
  const TextPart(this.text);
  final String text;
}

/// A web page the agent wrote.
class HtmlPart extends ReplyPart {
  const HtmlPart(this.code);
  final String code;
}

/// An Elpian program the agent wrote.
class ElpianPart extends ReplyPart {
  const ElpianPart(this.code);
  final String code;
}

/// A block still being written: half a page is never shown or run.
class PendingPart extends ReplyPart {
  const PendingPart();
}

class AgentReply {
  const AgentReply({this.surface, this.pendingSurface = false, this.parts = const [], this.replies = const []});

  /// The AG-UI card, when the reply has one.
  final AgUiSurface? surface;

  /// An AG-UI card is open and not closed yet.
  final bool pendingSurface;

  /// The rest, in order.
  final List<ReplyPart> parts;

  /// The answers the agent offers (at most [maxReplies]).
  final List<String> replies;

  bool get isEmpty => surface == null && !pendingSurface && parts.every((p) => p is TextPart && p.text.trim().isEmpty);
}

/// The words (`html`, `elpian`) that open a block this app runs.
const _htmlLangs = {'html', 'htm', 'webpage'};
const _elpianLangs = {'elpian', 'elpian-js'};

final _openLine = RegExp(r'^\s*```\s*([\w+#.-]*)\s*$');

/// Splits markdown into text and the blocks that are more than text. Any other fence (code in
/// Python, a chart) stays inside the text and is drawn by the markdown renderer.
List<ReplyPart> splitReplyBlocks(String markdown) {
  final parts = <ReplyPart>[];
  final text = StringBuffer();
  void flushText() {
    final t = text.toString();
    if (t.trim().isNotEmpty) parts.add(TextPart(t.trim()));
    text.clear();
  }

  final lines = markdown.split('\n');
  var i = 0;
  while (i < lines.length) {
    final line = lines[i];
    final open = _openLine.firstMatch(line);
    if (open == null) {
      text.writeln(line);
      i++;
      continue;
    }
    final lang = open.group(1)!.toLowerCase();
    // Find the line that closes this fence.
    var end = -1;
    for (var j = i + 1; j < lines.length; j++) {
      if (lines[j].trim() == '```') {
        end = j;
        break;
      }
    }
    final runs = _htmlLangs.contains(lang) || _elpianLangs.contains(lang);
    if (!runs) {
      // Plain code: keep it whole in the text, closed or still being written.
      final stop = end < 0 ? lines.length - 1 : end;
      for (var j = i; j <= stop; j++) {
        text.writeln(lines[j]);
      }
      i = stop + 1;
      continue;
    }
    flushText();
    if (end < 0) {
      parts.add(const PendingPart());
      break;
    }
    final code = lines.sublist(i + 1, end).join('\n');
    if (code.trim().isNotEmpty) parts.add(_htmlLangs.contains(lang) ? HtmlPart(code) : ElpianPart(code));
    i = end + 1;
  }
  flushText();
  return parts;
}

/// Reads a reply: the offered answers, the AG-UI card, then the blocks of what is left.
AgentReply parseAgentReply(String reply) {
  final offered = parseReplies(reply);
  final parsed = parseAgUiBody(offered.text);
  return AgentReply(
    surface: parsed.surface != null && parsed.surface!.root != null ? parsed.surface : null,
    pendingSurface: parsed.pending,
    parts: splitReplyBlocks(parsed.caption),
    replies: offered.replies,
  );
}

/// The reply as text a person can copy, put in the composer or send: the markdown, with web
/// pages kept as the code they are, and without what is not text (the AG-UI card, an Elpian
/// program, the offered answers). A raw card of JSON must never reach a chat of another network.
String agentReplyText(String reply) {
  final r = parseAgentReply(reply);
  final out = <String>[];
  for (final p in r.parts) {
    switch (p) {
      case TextPart(:final text):
        out.add(text);
      case HtmlPart(:final code):
        out.add('```html\n$code\n```');
      case ElpianPart() || PendingPart():
        break;
    }
  }
  return out.join('\n\n').trim();
}
