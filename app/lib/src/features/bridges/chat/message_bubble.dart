import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/messenger_gateway.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/theme_chrome.dart';
import '../../../data/models/messenger.dart';
import '../../../shared/widgets/avatar.dart';
import '../plugins/chat_kit.dart';
import '../plugins/plugin_contract.dart';
import 'media_view.dart';
import 'message_text.dart';
import 'timeline.dart';

/// One message of a bridged chat, drawn with the app's own chat bubble (so every theme
/// pack gives it its shape, fill and border).
///
/// What a plugin adds (labels, a poll, a card, link previews) sits in three places of the
/// bubble; the message is complete without them.
class BridgedBubble extends StatelessWidget {
  const BridgedBubble({
    super.key,
    required this.entry,
    required this.chat,
    required this.api,
    this.slots,
    this.selected = false,
    this.selecting = false,
    this.highlighted = false,
    this.onTap,
    this.onLongPress,
    this.onReply,
    this.onReact,
    this.onOpenQuote,
    this.onOpenLink,
    this.onPluginEvent,
    this.onWho,
  });

  final MessageEntry entry;
  final BridgedChat chat;
  final MessengerApi api;
  final PluginSlots? slots;
  final bool selected;
  final bool selecting;
  final bool highlighted;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onReply;
  final void Function(String key)? onReact;
  final void Function(BridgedMessage target)? onOpenQuote;
  final void Function(Uri url)? onOpenLink;
  final PluginEventSink? onPluginEvent;
  final void Function(BridgedReaction reaction)? onWho;

  BridgedMessage get m => entry.message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mine = m.sender.me;
    final group = chat.kind != 'dm';

    // A notice from the network (someone joined, a call) is a line, not a bubble.
    if (m.kind == 'notice' && m.sender.id.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs, horizontal: AppSpacing.lg),
        child: Center(child: Text(m.body, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant))),
      );
    }

    final fg = mine ? scheme.onPrimaryContainer : scheme.onSurface;
    final showAvatar = group && !mine;
    final bubble = _SwipeToReply(
      enabled: onReply != null && !selecting && chat.caps.reply && !m.redacted,
      onReply: onReply,
      mine: mine,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        onSecondaryTap: onLongPress,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: selected ? scheme.primary.withValues(alpha: .14) : (highlighted ? scheme.tertiary.withValues(alpha: .18) : Colors.transparent),
            borderRadius: BorderRadius.circular(AppSpacing.sm),
          ),
          padding: EdgeInsetsDirectional.only(start: AppSpacing.sm, end: AppSpacing.sm, top: entry.first ? AppSpacing.xxs + 2 : 1, bottom: entry.last ? AppSpacing.xxs + 2 : 1),
          child: Row(
            mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (selecting) Padding(padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs), child: Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 20, color: selected ? scheme.primary : scheme.outline)),
              if (showAvatar) Padding(padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs), child: _SenderAvatar(sender: m.sender, api: api, visible: entry.last)),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: (MediaQuery.sizeOf(context).width * (MediaQuery.sizeOf(context).width > 700 ? .5 : .78)).clamp(240.0, 560.0)),
                  child: Column(
                    crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _bubble(context, fg, group),
                      if (m.reactions.isNotEmpty && !m.redacted) _reactions(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return bubble;
  }

  Widget _bubble(BuildContext context, Color fg, bool group) {
    final scheme = Theme.of(context).colorScheme;
    final mine = m.sender.me;
    final text = Theme.of(context).textTheme.bodyMedium!.copyWith(color: fg, height: 1.35);
    final hasMedia = m.media != null && !m.redacted;
    final caption = _caption();
    final stickerOnly = m.kind == 'sticker' && hasMedia;

    final children = <Widget>[];
    if (!mine && group && entry.first) {
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(m.sender.name.isEmpty ? m.sender.id : m.sender.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: senderColor(scheme, m.sender.id), fontWeight: FontWeight.w700, fontSize: 12.5)),
      ));
    }
    if (m.replyTo.isNotEmpty && !m.redacted) children.add(_quote(context, fg));
    if (m.redacted) {
      children.add(Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.block_rounded, size: 14, color: fg.withValues(alpha: .6)),
        const SizedBox(width: 6),
        Flexible(child: Text(context.l10n.thisMessageWasDeleted, style: text.copyWith(fontStyle: FontStyle.italic, color: fg.withValues(alpha: .6)))),
      ]));
    } else {
      for (final n in slots?.above ?? const <Map<String, dynamic>>[]) {
        children.add(_node(n));
      }
      if (hasMedia) {
        children.add(Padding(padding: EdgeInsets.only(bottom: caption || slots?.body != null ? 4 : 0), child: MessageMediaView(message: m, api: api, foreground: fg, hint: slots?.media)));
      }
      if (slots?.body != null) {
        children.add(_node(slots!.body!));
      } else if (caption) {
        children.add(AutoDirection(
          text: m.body,
          child: m.kind == 'emote'
              ? Text('* ${m.sender.name} ${m.body}', style: text.copyWith(fontStyle: FontStyle.italic))
              : NetworkMessageText(body: m.body, html: m.html, style: text, linkColor: mine ? fg : scheme.primary, onOpenLink: onOpenLink),
        ));
      }
      if (m.location.isNotEmpty && slots?.body == null) {
        children.add(Padding(padding: const EdgeInsets.only(top: 2), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.place_rounded, size: 16, color: fg), const SizedBox(width: 4), Flexible(child: Text(m.location, style: text))])));
      }
      for (final n in slots?.below ?? const <Map<String, dynamic>>[]) {
        children.add(_node(n));
      }
    }
    if (!stickerOnly) children.add(_footer(context, fg));

    if (stickerOnly) {
      return Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [...children, Padding(padding: const EdgeInsets.only(top: 2), child: _footer(context, scheme.onSurfaceVariant))]);
    }
    return Container(
      padding: hasMedia && !caption && slots == null ? const EdgeInsets.all(4) : ThemeChrome.chatBubblePadding(context),
      decoration: ThemeChrome.chatBubble(context, mine: mine, continued: !entry.first),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: fg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }

  /// Whether the body is drawn as the message's text: not when it only repeats a file's name,
  /// and not when a plugin draws the body.
  bool _caption() {
    if (m.body.trim().isEmpty && m.html.trim().isEmpty) return false;
    if (m.media != null && (m.body == m.media!.name)) return false;
    return true;
  }

  Widget _node(Map<String, dynamic> node) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: PluginNodeView(
          key: ValueKey('${m.id}|${node.hashCode}'),
          node: node,
          onEvent: (h, d) => onPluginEvent?.call(h, d),
          imageUrl: (r) => api.mediaUrlNow(r),
        ),
      );

  Widget _quote(BuildContext context, Color fg) {
    final scheme = Theme.of(context).colorScheme;
    final target = entry.replied;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.xs),
        onTap: target == null ? null : () => onOpenQuote?.call(target),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          decoration: BoxDecoration(
            color: fg.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(AppSpacing.xs),
            border: BorderDirectional(start: BorderSide(color: scheme.primary, width: 3)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(target == null ? context.l10n.earlierMessage : (target.sender.me ? appL10n.data('You') : target.sender.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700, fontSize: 12)),
            Text(target == null ? context.l10n.notLoaded : previewOf(target), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg.withValues(alpha: .75), fontSize: 12.5)),
          ]),
        ),
      ),
    );
  }

  Widget _footer(BuildContext context, Color fg) {
    final style = TextStyle(color: fg.withValues(alpha: .6), fontSize: 10.5);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [
        if (m.edited && !m.redacted) Text(context.l10n.edited, style: style),
        Text(clock(m.at), style: style),
      ]),
    );
  }

  Widget _reactions(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Wrap(spacing: 4, runSpacing: 4, children: [
        for (final r in m.reactions)
          Semantics(
            label: '${r.key} ${r.count}${r.mine ? ', you reacted' : ''}',
            button: true,
            child: InkWell(
              key: ValueKey('reaction-${m.id}-${r.key}'),
              borderRadius: BorderRadius.circular(999),
              onTap: onReact == null || !chat.caps.reaction ? null : () => onReact!(r.key),
              onLongPress: onWho == null ? null : () => onWho!(r),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: r.mine ? scheme.primary.withValues(alpha: .18) : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: r.mine ? scheme.primary.withValues(alpha: .7) : scheme.outlineVariant.withValues(alpha: .5)),
                ),
                child: Text(r.count > 1 ? '${r.key} ${r.count}' : r.key, style: TextStyle(fontSize: 12.5, color: scheme.onSurface, fontWeight: r.mine ? FontWeight.w700 : FontWeight.w500)),
              ),
            ),
          ),
      ]),
    );
  }
}

/// A name colour per sender, from the theme's own accents, so it follows the pack.
Color senderColor(ColorScheme s, String id) {
  final palette = [s.primary, s.tertiary, s.secondary, s.error, Color.lerp(s.primary, s.tertiary, .5)!, Color.lerp(s.secondary, s.error, .4)!];
  var h = 0;
  for (final c in id.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return palette[h % palette.length];
}

class _SenderAvatar extends StatelessWidget {
  const _SenderAvatar({required this.sender, required this.api, required this.visible});
  final BridgedSender sender;
  final MessengerApi api;
  final bool visible;
  static const radius = 15.0;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox(width: radius * 2, height: radius * 2);
    final scheme = Theme.of(context).colorScheme;
    final url = sender.avatar.isEmpty ? null : api.mediaUrlNow(sender.avatar);
    final name = sender.name.trim().isEmpty ? sender.id : sender.name.trim();
    return AppAvatar(
      name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase(),
      color: senderColor(scheme, sender.id),
      radius: radius,
      image: url == null ? null : NetworkImage(url),
    );
  }
}

/// Dragging a bubble toward the middle of the screen replies to it.
class _SwipeToReply extends StatefulWidget {
  const _SwipeToReply({required this.child, required this.enabled, required this.mine, this.onReply});
  final Widget child;
  final bool enabled;
  final bool mine;
  final VoidCallback? onReply;

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  double _dx = 0;
  bool _fired = false;
  static const _trigger = 56.0;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (d) {
        // Toward the middle only: right for their messages, left for yours.
        final next = (_dx + d.delta.dx);
        setState(() => _dx = widget.mine ? next.clamp(-_trigger * 1.3, 0.0) : next.clamp(0.0, _trigger * 1.3));
        if (!_fired && _dx.abs() >= _trigger) {
          _fired = true;
          HapticFeedback.selectionClick();
        }
      },
      onHorizontalDragEnd: (_) {
        if (_fired) widget.onReply?.call();
        setState(() {
          _dx = 0;
          _fired = false;
        });
      },
      onHorizontalDragCancel: () => setState(() {
        _dx = 0;
        _fired = false;
      }),
      child: Stack(alignment: widget.mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart, children: [
        if (_dx != 0)
          Positioned(
            left: widget.mine ? null : 8,
            right: widget.mine ? 8 : null,
            child: Opacity(opacity: (_dx.abs() / _trigger).clamp(0.0, 1.0), child: Icon(Icons.reply_rounded, color: scheme.primary)),
          ),
        Transform.translate(offset: Offset(_dx, 0), child: widget.child),
      ]),
    );
  }
}
