import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../agui/agui.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/services/buddy_service.dart';
import '../files/presentation/html_preview/html_preview.dart';
import '../rooms/presentation/widgets/workspace_links.dart';
import '../search_feed/presentation/rich_post_content.dart';
import '../tools/connect/mcp_login_card.dart';
import '../tools/domain/mcp_directory.dart' show LoginCard;
import '../tools/elpian_app/elpian_app_view.dart';
import 'reply_blocks.dart';

/// How an agent's reply reaches the node's own features: the signed actions behind an AG-UI
/// approval, the sign-in of an app, the files and pages an agent delivered. Without it (a
/// test, a server with no node behind it) the reply is still drawn, only cards that need the
/// node answer nothing.
class AgentRichHost {
  const AgentRichHost({this.service, this.spaceId = '', this.roomId = ''});

  /// The signed-in node.
  final BuddyService? service;

  /// The thread this reply is in (the person's hidden workspace and its room), once known: an approval
  /// card acts on it, and an Elpian program runs in it.
  final String spaceId;
  final String roomId;

  AgentRichHost inThread(String space, String room) => AgentRichHost(service: service, spaceId: space, roomId: room);

  /// Media in a reply is the node's own (a stored file, a page it serves) or it is not loaded.
  /// An agent read the chat to write the reply, and what is in a chat is anyone's text: an
  /// address in the reply must never be fetched, since the address itself could carry what
  /// the agent read.
  String mediaUrl(String raw) {
    final s = service;
    if (s == null) return blockedMediaUrl;
    final resolved = s.resolveContentUrl(raw);
    final lower = resolved.toLowerCase();
    if (lower.startsWith('data:')) return resolved;
    final uri = Uri.tryParse(resolved);
    final base = Uri.tryParse(s.client.baseUrl);
    if (uri == null || base == null || !uri.hasAuthority) return blockedMediaUrl;
    final same = uri.scheme == base.scheme && uri.host == base.host && uri.port == base.port;
    return same ? resolved : blockedMediaUrl;
  }

  Map<String, String> get headers => service?.authHeaders() ?? const {};

  Future<void> openLink(BuildContext context, String link) async {
    final s = service;
    if (s != null) return openWorkspaceLink(context, s, link);
    // No node: only an ordinary web address, in the browser.
    final uri = Uri.tryParse(link);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

/// An agent's reply, drawn as richly as the node's own chats draw an agent's message:
/// markdown (code with highlighting, tables, lists, callouts, charts), AG-UI cards with their
/// actions, the answers it offers as chips, a skeleton while a card is still being written,
/// an Elpian program, and a web page it can run when the person asks.
///
/// What the reply cannot do is reach the chat's network: this is drawn beside the chat, and the
/// only way anything goes there is the person's own Send.
class AgentReplyView extends StatelessWidget {
  const AgentReplyView({super.key, required this.reply, required this.id, this.host = const AgentRichHost(), this.onFollowUp, this.showReplies = false, this.textStyle});

  /// What the agent wrote.
  final String reply;

  /// Which exchange this is (what was answered in a card stays answered).
  final String id;
  final AgentRichHost host;

  /// A card answered, or a chip tapped: what to tell the agent next. Null for an exchange that
  /// is over (the agent is not asked again from it).
  final void Function(String text)? onFollowUp;

  /// Whether the offered answers are shown: only for the latest reply.
  final bool showReplies;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final AgentReply parsed;
    try {
      parsed = parseAgentReply(reply);
    } catch (_) {
      // One odd reply never greys out the chat.
      return SelectableText(reply, style: textStyle);
    }
    final children = <Widget>[];
    final surface = parsed.surface;
    if (surface != null) {
      children.add(AgUiSurfaceView(
        surface: surface,
        messageId: id,
        onReply: onFollowUp == null ? null : (value, {meta}) => onFollowUp!(value),
      ));
    } else if (parsed.pendingSurface) {
      children.add(const AgUiSkeleton());
    }
    for (final part in parsed.parts) {
      children.add(switch (part) {
        TextPart(:final text) => RichPostContent(
            text,
            headers: host.headers,
            resolveUrl: host.mediaUrl,
            onLinkTap: (link) => host.openLink(context, link),
          ),
        HtmlPart(:final code) => AgentWebBlock(code: code),
        ElpianPart(:final code) => AgentElpianBlock(code: code, service: host.service, spaceId: host.spaceId, roomId: host.roomId),
        PendingPart() => const AgUiSkeleton(),
      });
    }
    if (showReplies && onFollowUp != null && parsed.replies.isNotEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: AgUiReplyChips(key: ValueKey('replies-$id'), replies: parsed.replies, onPick: onFollowUp!),
      ));
    }
    if (children.isEmpty) return const SizedBox.shrink();
    Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.xs), child: children[i]),
      ],
    );
    final s = host.service;
    if (s != null) {
      body = AgUiActions(
        invoke: (namespace, action, b) => s.invokeAction(namespace, action, body: b),
        spaceId: host.spaceId,
        roomId: host.roomId,
        connectBuilder: (context, props) {
          final card = LoginCard.fromProps(props);
          return card == null ? const SizedBox.shrink() : McpLoginCardView(service: s, card: card);
        },
        child: body,
      );
    }
    return body;
  }
}

/// A web page an agent wrote: its code, and a button that runs it. It runs only when the person
/// taps, with no network at all (see [lockedHtml]) and links that open only when tapped.
class AgentWebBlock extends StatefulWidget {
  const AgentWebBlock({super.key, required this.code});
  final String code;

  @override
  State<AgentWebBlock> createState() => _AgentWebBlockState();
}

class _AgentWebBlockState extends State<AgentWebBlock> {
  bool _run = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 0),
          child: Row(children: [
            Icon(Icons.language_rounded, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(context.l10n.webPage, style: const TextStyle(fontWeight: FontWeight.w700))),
            if (htmlPreviewSupported)
              TextButton.icon(
                key: const ValueKey('web-run'),
                onPressed: () => setState(() => _run = !_run),
                icon: Icon(_run ? Icons.code_rounded : Icons.play_arrow_rounded, size: 18),
                label: Text(_run ? context.l10n.showCode : context.l10n.runPage),
              ),
          ]),
        ),
        if (_run && htmlPreviewSupported)
          SizedBox(height: 360, child: htmlPreview(key: ValueKey('web-${widget.code.hashCode}'), html: lockedHtml(widget.code), locked: true))
        else
          Padding(padding: const EdgeInsets.all(8), child: RichPostContent('```html\n${widget.code}\n```')),
        if (_run)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Text(context.l10n.runsWithNoNetworkLinksOpen, style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
          ),
      ]),
    );
  }
}

/// An Elpian program an agent wrote, drawn by the Elpian engine in the person's theme. It has
/// no network; without a node it is shown as code.
class AgentElpianBlock extends StatelessWidget {
  const AgentElpianBlock({super.key, required this.code, this.service, this.spaceId = '', this.roomId = ''});
  final String code;
  final BuddyService? service;
  final String spaceId;
  final String roomId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = service;
    if (s == null) {
      return RichPostContent('```js\n$code\n```');
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 120, maxHeight: 420),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 360,
        child: ElpianAppView(
          key: ValueKey('elpian-${code.hashCode}'),
          service: s,
          page: 'desk://report',
          entry: 'report.js',
          code: code,
          spaceId: spaceId,
          roomId: roomId,
          title: 'Elpian',
        ),
      ),
    );
  }
}


/// The files an agent made while it worked (a report, a page, a spreadsheet), each a chip that opens
/// the file the way the node's chats open one an agent delivered. Without a node there is nothing to
/// open, and nothing is shown.
class AgentFiles extends StatelessWidget {
  const AgentFiles({super.key, required this.ids, required this.host});
  final List<String> ids;
  final AgentRichHost host;

  @override
  Widget build(BuildContext context) {
    final service = host.service;
    if (service == null || ids.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xxs, children: [
      for (final id in ids.take(12)) _FileChip(key: ValueKey('file-$id'), id: id, host: host),
    ]);
  }
}

class _FileChip extends StatefulWidget {
  const _FileChip({super.key, required this.id, required this.host});
  final String id;
  final AgentRichHost host;

  @override
  State<_FileChip> createState() => _FileChipState();
}

class _FileChipState extends State<_FileChip> {
  late final Future<String> _name = _load();

  Future<String> _load() async {
    try {
      final f = await widget.host.service!.fetchFile(widget.id);
      return f.name.isEmpty ? context.l10n.file : f.name;
    } catch (_) {
      return context.l10n.file;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _name,
      builder: (context, snap) => ActionChip(
        avatar: const Icon(Icons.insert_drive_file_outlined, size: 16),
        label: Text(snap.data ?? context.l10n.file2, overflow: TextOverflow.ellipsis),
        onPressed: () => unawaited(widget.host.openLink(context, 'attachment://${widget.id}')),
      ),
    );
  }
}
