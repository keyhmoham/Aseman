import 'package:flutter/material.dart';

import '../../search_feed/presentation/rich_post_content.dart';
import 'html_text.dart';

/// Whether [body] is written in markdown that has structure (a code block, a heading, a
/// table, a list) and so reads better drawn as such than as one run of text.
///
/// A line of a network's own marks (`*bold*` of WhatsApp) is not structure, and a code span
/// written on one line (WhatsApp's "```word```") is not a code block: a fence counts only when
/// every fence line stands alone, so that one stray line cannot swallow the rest of a message.
bool bodyHasMarkdownBlocks(String body) {
  if (body.length > maxHtmlChars) return false;
  final lines = body.split('\n');
  var fences = 0;
  var list = 0;
  var maxList = 0;
  var heading = false;
  var table = false;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trimRight();
    final t = line.trimLeft();
    if (t.startsWith('```')) {
      // Opening and closing lines only: ```lang or ```.
      if (!RegExp(r'^```[\w+#.-]*$').hasMatch(t)) return false;
      fences++;
      continue;
    }
    if (fences.isOdd) continue; // inside a code block
    if (RegExp(r'^#{1,6}\s+\S').hasMatch(t)) heading = true;
    if (RegExp(r'^([-*+]|\d+\.)\s+\S').hasMatch(t)) {
      list++;
      if (list > maxList) maxList = list;
    } else {
      list = 0;
    }
    if (t.startsWith('|') && t.endsWith('|') && i + 1 < lines.length && RegExp(r'^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*$').hasMatch(lines[i + 1])) {
      table = true;
    }
  }
  // An unclosed fence is a message still typed, or a stray line: not a code block.
  final fenced = fences >= 2 && fences.isEven;
  if (fences.isOdd) return false;
  return fenced || heading || table || maxList >= 2;
}

/// The text of a message someone sent, drawn as richly as it is safe to draw something
/// someone else wrote: markdown structure (code with its highlighting, headings, lists,
/// tables, quotes, charts) when the body has any, else the network's own formatting (the
/// bridge's HTML, read into a short list of tags) and plain text with links.
///
/// Nothing here fetches an address or draws an entity from the text: it is the app's
/// untrusted reading of markdown (`trusted: false`), never the agent surfaces.
class NetworkMessageText extends StatelessWidget {
  const NetworkMessageText({super.key, required this.body, this.html = '', required this.style, this.linkColor, this.onOpenLink});
  final String body;
  final String html;
  final TextStyle style;
  final Color? linkColor;
  final void Function(Uri url)? onOpenLink;

  @override
  Widget build(BuildContext context) {
    if (!bodyHasMarkdownBlocks(body)) {
      return RichMessageText(body: body, html: html, style: style, linkColor: linkColor, onOpenLink: onOpenLink);
    }
    // The markdown view sets its own sizes for a feed post; a bubble's text is a little larger.
    final scaler = MediaQuery.textScalerOf(context);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scaler.scale(1) * 1.12)),
      child: RichPostContent(
        body,
        trusted: false,
        onLinkTap: (link) async {
          final uri = Uri.tryParse(link.trim());
          if (uri != null && safeLink(uri)) onOpenLink?.call(uri);
        },
      ),
    );
  }
}
