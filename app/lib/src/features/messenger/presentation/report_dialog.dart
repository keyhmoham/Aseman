import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../data/services/buddy_service.dart';
import '../../../shared/widgets/overlay_panels.dart';

/// Why something is reported (`spaces.message_report` / `users.dm_report`).
/// Expo DM reasons: spam|harassment|inappropriate|scam|other (no abuse).
const reportReasons = <(String, String)>[
  ('spam', 'Spam'),
  ('harassment', 'Harassment or bullying'),
  ('scam', 'Scam or fraud'),
  ('inappropriate', 'Inappropriate content'),
  ('other', 'Something else')
];

/// Asks why a message (or a whole chat, when [messageId] is empty) is being
/// reported and sends the report to the node's admins. Returns whether a
/// report was sent. Direct chats use [peer] → `users.dm_report`.
Future<bool> reportToAdmins(BuildContext context, BuddyService service,
    {String spaceId = '',
    String roomId = '',
    String peer = '',
    String messageId = ''}) async {
  final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
  final result = wide
      ? await showDockedPanel<(String, String)>(
          context: context,
          width: 420,
          barrierLabel: context.l10n.closeReport,
          builder: (_) => _ReportDialog(chat: messageId.isEmpty, docked: true),
        )
      : await showAppDialog<(String, String)>(
          context: context,
          builder: (_) => _ReportDialog(chat: messageId.isEmpty),
        );
  if (result == null || !context.mounted) return false;
  try {
    if (peer.isNotEmpty) {
      await service.reportDirect(peer,
          messageId: messageId, reason: result.$1, note: result.$2);
    } else {
      await service.reportChat(spaceId, roomId,
          messageId: messageId, reason: result.$1, note: result.$2);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.l10n.reportedTheAdminsWillTakeA)));
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.couldNotReport(e))));
    }
    return false;
  }
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog({required this.chat, this.docked = false});

  /// A whole chat rather than one message.
  final bool chat;

  /// Full-height drawer from the right, used on a desktop window.
  final bool docked;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  String? _reason;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final form = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              widget.chat
                  ? context.l10n.theNodeSAdminsWillSee
                  : context.l10n.theNodeSAdminsWillSee2,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          RadioGroup<String>(
              groupValue: _reason,
              onChanged: (v) => setState(() => _reason = v),
              child: Column(children: [
                for (final (value, label) in reportReasons)
                  RadioListTile<String>(
                      value: value,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(label))
              ])),
          const SizedBox(height: 8),
          TextField(
              controller: _note,
              maxLength: 1000,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                  labelText: context.l10n.anythingToAddOptional,
                  border: const OutlineInputBorder()))
        ]);
    final actions = [
      TextButton(
          onPressed: () => Navigator.pop(context), child: Text(context.l10n.cancel)),
      FilledButton(
          onPressed: _reason == null
              ? null
              : () => Navigator.pop(context, (_reason!, _note.text)),
          child: Text(context.l10n.report))
    ];
    if (widget.docked) {
      return Material(
        color: scheme.surface,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Icon(Icons.flag_outlined, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.chat ? context.l10n.reportThisChat : context.l10n.reportThisMessage,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Expanded(child: SingleChildScrollView(child: form)),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
              ],
            ),
          ),
        ),
      );
    }
    return AlertDialog(
        icon: const Icon(Icons.flag_outlined),
        title: Text(widget.chat ? context.l10n.reportThisChat : context.l10n.reportThisMessage),
        content: SizedBox(width: 420, child: SingleChildScrollView(child: form)),
        actions: actions);
  }
}
