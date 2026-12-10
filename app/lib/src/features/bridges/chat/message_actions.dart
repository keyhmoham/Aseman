import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/messenger.dart';
import '../../../shared/widgets/overlay_panels.dart';
import 'media_view.dart';
import 'timeline.dart';

enum MessageActionKind { react, reply, copy, edit, delete, select, askAgent, details }

class MessageChoice {
  const MessageChoice(this.kind, {this.emoji = ''});
  final MessageActionKind kind;
  final String emoji;
}

/// The sheet a long-press opens: quick reactions on top (only the ones the network allows),
/// then what can be done to this message. What the network cannot do is not offered, and
/// edit and delete are offered only inside the window the bridge states.
Future<MessageChoice?> showMessageActions(
  BuildContext context, {
  required BridgedMessage message,
  required BridgedChat chat,
  required bool canAskAgent,
  DateTime? now,
}) {
  final caps = chat.caps;
  final canEdit = canEditNow(message, caps, now: now);
  final canDelete = canDeleteNow(message, caps, now: now);
  final mine = {for (final r in message.reactions) if (r.mine) r.key};
  return showAppSheet<MessageChoice>(
    context,
    _ActionsSheet(
      message: message,
      reactions: caps.reaction && !message.redacted ? quickReactions(caps) : const [],
      mine: mine,
      reply: caps.reply && !message.redacted,
      copy: !message.redacted && (message.body.isNotEmpty || message.poll != null),
      edit: canEdit,
      delete: canDelete,
      askAgent: canAskAgent && !message.redacted,
    ),
  );
}

class _ActionsSheet extends StatelessWidget {
  const _ActionsSheet({required this.message, required this.reactions, required this.mine, required this.reply, required this.copy, required this.edit, required this.delete, required this.askAgent});
  final BridgedMessage message;
  final List<String> reactions;
  final Set<String> mine;
  final bool reply, copy, edit, delete, askAgent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget tile(IconData icon, String label, MessageActionKind kind, {String? subtitle, Color? color, Key? key}) => ListTile(
          key: key,
          leading: Icon(icon, color: color),
          title: Text(label, style: TextStyle(color: color)),
          subtitle: subtitle == null ? null : Text(subtitle),
          onTap: () => Navigator.pop(context, MessageChoice(kind)),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.xs),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(previewOf(message), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
            ),
          ),
          if (reactions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (final e in reactions)
                  Semantics(
                    button: true,
                    label: mine.contains(e) ? context.l10n.removeReaction(e) : context.l10n.react(e),
                    child: InkResponse(
                      key: ValueKey('react-$e'),
                      radius: 26,
                      onTap: () => Navigator.pop(context, MessageChoice(MessageActionKind.react, emoji: e)),
                      child: Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: mine.contains(e) ? scheme.primary.withValues(alpha: .2) : scheme.surfaceContainerHighest.withValues(alpha: .6)),
                        child: Text(e, style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                  ),
              ]),
            ),
          const Divider(height: 1),
          if (reply) tile(Icons.reply_rounded, context.l10n.reply, MessageActionKind.reply, key: const ValueKey('act-reply')),
          if (copy) tile(Icons.copy_rounded, context.l10n.copy, MessageActionKind.copy, key: const ValueKey('act-copy')),
          if (edit) tile(Icons.edit_rounded, context.l10n.edit, MessageActionKind.edit, key: const ValueKey('act-edit')),
          tile(Icons.check_circle_outline_rounded, context.l10n.select, MessageActionKind.select, key: const ValueKey('act-select')),
          if (askAgent) tile(Icons.auto_awesome_rounded, context.l10n.askAnAgentAboutThis, MessageActionKind.askAgent, subtitle: context.l10n.onlyYouSeeTheAnswer, key: const ValueKey('ask-about-this')),
          tile(Icons.info_outline_rounded, context.l10n.details, MessageActionKind.details, key: const ValueKey('act-details')),
          if (delete) tile(Icons.delete_outline_rounded, context.l10n.delete2, MessageActionKind.delete, color: scheme.error, key: const ValueKey('act-delete')),
        ]),
      ),
    );
  }
}

/// Who sent a message, when, and who reacted how.
Future<void> showMessageDetails(BuildContext context, BridgedMessage m, String platformName) => showAppSheet<void>(
      context,
      SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(context.l10n.messageDetails, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: AppSpacing.sm),
            _row(context, appL10n.data('From'), m.sender.me ? appL10n.data('You') : (m.sender.name.isEmpty ? m.sender.id : m.sender.name)),
            _row(context, appL10n.data('Sent'), '${dayLabel(m.at)} · ${clock(m.at)}'),
            _row(context, appL10n.data('Network'), platformName),
            if (m.edited) _row(context, appL10n.data('Edited'), appL10n.data('Yes')),
            if (m.media != null && humanSize(m.media!.size).isNotEmpty) _row(context, appL10n.data('Size'), humanSize(m.media!.size)),
            if (m.reactions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(context.l10n.reactions, style: Theme.of(context).textTheme.labelLarge),
              for (final r in m.reactions) _reactionRow(context, r),
            ],
          ]),
        ),
      ),
    );

/// Who reacted with one emoji.
Future<void> showReactionPeople(BuildContext context, BridgedReaction r) => showAppSheet<void>(
      context,
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [_reactionRow(context, r)]),
        ),
      ),
    );

Widget _reactionRow(BuildContext context, BridgedReaction r) {
  final scheme = Theme.of(context).colorScheme;
  final String who;
  if (r.by.isEmpty) {
    who = r.mine && r.count == 1 ? context.l10n.you : '${r.count} ${r.count == 1 ? 'person' : 'people'}${r.mine ? ', including you' : ''}';
  } else {
    who = r.by.join(', ') + (r.count > r.by.length ? ' and ${r.count - r.by.length} more' : '');
  }
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Text(r.key, style: const TextStyle(fontSize: 22)),
      const SizedBox(width: AppSpacing.sm),
      Expanded(child: Text(who, style: TextStyle(color: scheme.onSurface))),
    ]),
  );
}

Widget _row(BuildContext context, String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 84, child: Text(k, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
        Expanded(child: Text(v)),
      ]),
    );
