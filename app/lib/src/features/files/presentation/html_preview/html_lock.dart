/// A page that cannot reach the network: what a person may be shown from an agent's
/// answer about a chat, where the page is not theirs but words from someone else may
/// have shaped it. The policy lets the page's own inline scripts and styles run and draw
/// from `data:` images, and nothing else: no request, no frame, no form, no base.
library;

const _policy = "default-src 'none'; img-src data: blob:; media-src data: blob:; "
    "font-src data:; style-src 'unsafe-inline'; script-src 'unsafe-inline'; "
    "form-action 'none'; base-uri 'none'";

final _doctype = RegExp(r'^\s*<!doctype[^>]*>', caseSensitive: false);

/// [html] with the content security policy first, where a page cannot move it (after a
/// doctype, which must stay the first thing so the page is not drawn in quirks mode).
String lockedHtml(String html) {
  const meta = '<meta http-equiv="Content-Security-Policy" content="$_policy">';
  final d = _doctype.firstMatch(html);
  if (d == null) return '$meta$html';
  return '${html.substring(0, d.end)}$meta${html.substring(d.end)}';
}
