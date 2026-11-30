import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/repositories/agent_overlay_repository.dart';

/// The words the app uses wherever an agent's work appears next to a chat. They
/// say the one thing that must never be in doubt: it stays with the person.
String onlyYouNotice(String platformName) => 'Only visible to you — not sent to $platformName';

/// Asks to let the person's agents read a chat. Returns true when allowed.
Future<bool> showAgentConsent(BuildContext context, {required String platformName, required String chatTitle}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.lock_person_outlined),
      title: const Text('Let your agents read this chat?'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('When you ask an agent about "$chatTitle", the messages you choose are sent to your Decillion to be read and answered.'),
        const SizedBox(height: 12),
        _bullet('Only when you ask. Agents do not read this chat on their own.'),
        _bullet('What they write stays with you. It is never sent to $platformName or to anyone in this chat.'),
        _bullet('Sending something is always your own, separate action.'),
        _bullet('You can turn this off for this chat at any time.'),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow for this chat')),
      ],
    ),
  );
  return ok ?? false;
}

Widget _bullet(String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(top: 6, right: 8), child: Icon(Icons.circle, size: 6)),
        Expanded(child: Text(text)),
      ]),
    );

/// What the person chose to ask.
class AskChoice {
  const AskChoice({required this.instruction, required this.agent, required this.computer, required this.onlySelected});
  final String instruction;
  final String agent;
  final bool computer;
  final bool onlySelected;
}

const quickAsks = <(String, String)>[
  ('Summarise', 'Summarise this conversation briefly. Say what is being asked of me and anything still open.'),
  ('Draft a reply', 'Draft a reply for me to send. Keep my usual tone and be brief. Give only the text of the reply.'),
  ('Find tasks', 'List the tasks, dates and decisions in this conversation that I should act on.'),
  ('Translate', 'Translate the messages into English and tell me the tone.'),
];

/// The sheet where the person says what to ask and which agent should answer.
Future<AskChoice?> showAskAgentSheet(
  BuildContext context, {
  required String platformName,
  required List<AgentChoice> agents,
  String? initial,
  int? selectedCount,
}) {
  return showModalBottomSheet<AskChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: _AskSheet(platformName: platformName, agents: agents, initial: initial, selectedCount: selectedCount),
    ),
  );
}

class _AskSheet extends StatefulWidget {
  const _AskSheet({required this.platformName, required this.agents, this.initial, this.selectedCount});
  final String platformName;
  final List<AgentChoice> agents;
  final String? initial;
  final int? selectedCount;
  @override
  State<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<_AskSheet> {
  late final _text = TextEditingController(text: widget.initial ?? '');
  late String _agent = widget.agents.isEmpty ? 'brain' : widget.agents.first.id;
  bool _computer = true;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _go() {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    Navigator.pop(context, AskChoice(instruction: t, agent: _agent, computer: _computer, onlySelected: widget.selectedCount != null));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.auto_awesome_rounded, color: scheme.primary),
            const SizedBox(width: 8),
            Text('Ask an agent', style: Theme.of(context).textTheme.titleLarge),
          ]),
          const SizedBox(height: 4),
          Text(onlyYouNotice(widget.platformName), style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 12),
          if (widget.selectedCount != null) Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Chip(avatar: const Icon(Icons.check_rounded, size: 16), label: Text('About ${widget.selectedCount == 1 ? 'the message you chose' : '${widget.selectedCount} messages'}')),
          ),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final q in quickAsks) ActionChip(label: Text(q.$1), onPressed: () => setState(() => _text.text = q.$2)),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            minLines: 2,
            maxLines: 6,
            autofocus: true,
            textInputAction: TextInputAction.newline,
            decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'What should it do?'),
          ),
          const SizedBox(height: 12),
          if (widget.agents.length > 1)
            DropdownButtonFormField<String>(
              initialValue: _agent,
              decoration: const InputDecoration(labelText: 'Agent'),
              items: [for (final a in widget.agents) DropdownMenuItem(value: a.id, child: Text(a.kind == 'brain' ? 'Decillion (yours)' : a.name))],
              onChanged: (v) => setState(() => _agent = v ?? _agent),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use my computer'),
            subtitle: const Text('Lets it run code and open files on your personal computer.'),
            value: _computer,
            onChanged: (v) => setState(() => _computer = v),
          ),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _go, icon: const Icon(Icons.send_rounded, size: 18), label: const Text('Ask'))),
        ]),
      ),
    );
  }
}

/// One thing the person asked an agent, and its answer. It is drawn apart from
/// the chat's own bubbles (tinted, outlined, with the "only you" line) so it can
/// never be taken for a message that was sent.
class AgentExchangeCard extends StatefulWidget {
  const AgentExchangeCard({
    super.key,
    required this.exchange,
    required this.platformName,
    required this.onCancel,
    required this.onAnswer,
    required this.onUseAsDraft,
    required this.onSendAsMe,
  });
  final AgentExchange exchange;
  final String platformName;
  final VoidCallback onCancel;
  final void Function(String answer) onAnswer;

  /// Puts the answer in the composer for the person to edit. Sends nothing.
  final void Function(String text) onUseAsDraft;

  /// Sends the answer to the chat, as the person. Only after they confirm.
  final Future<void> Function(String text) onSendAsMe;

  @override
  State<AgentExchangeCard> createState() => _AgentExchangeCardState();
}

class _AgentExchangeCardState extends State<AgentExchangeCard> {
  final _answer = TextEditingController();

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _confirmSend(String text) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Send to ${widget.platformName} as you?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('This will be sent now, and the people in this chat will see it as your message:'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Theme.of(ctx).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
            child: Text(text, maxLines: 8, overflow: TextOverflow.ellipsis),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send')),
        ],
      ),
    );
    if (ok == true) await widget.onSendAsMe(text);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exchange;
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 12);
    return Container(
      key: ValueKey('agent-${e.runId}'),
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: .35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.tertiary.withValues(alpha: .5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.lock_outline_rounded, size: 14, color: scheme.tertiary),
          const SizedBox(width: 6),
          Expanded(child: Text(onlyYouNotice(widget.platformName), style: muted.copyWith(fontWeight: FontWeight.w600))),
          if (e.working) IconButton(tooltip: 'Stop', visualDensity: VisualDensity.compact, onPressed: widget.onCancel, icon: const Icon(Icons.stop_circle_outlined, size: 20)),
        ]),
        const SizedBox(height: 6),
        Text('You asked${e.agentName.isEmpty ? '' : ' ${e.agentName}'}${e.about.isEmpty ? '' : ' · ${e.about}'}', style: muted),
        Text(e.instruction, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (e.working) Row(children: [const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), const SizedBox(width: 8), Text('Working…', style: muted)]),
        if (e.waitingForPerson) _question(context, e),
        if (e.status == 'failed' || e.status == 'blocked') Text(e.error.isEmpty ? 'This did not finish.' : e.error, style: TextStyle(color: scheme.error)),
        if (e.status == 'cancelled') Text('Stopped.', style: muted),
        if (e.reply.isNotEmpty) ...[
          SelectableText(e.reply),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: e.reply)),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy'),
            ),
            OutlinedButton.icon(
              key: const ValueKey('use-as-draft'),
              onPressed: () => widget.onUseAsDraft(e.reply),
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: const Text('Use as draft'),
            ),
            FilledButton.tonalIcon(
              key: const ValueKey('send-as-me'),
              onPressed: () => _confirmSend(e.reply),
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Send as me…'),
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _question(BuildContext context, AgentExchange e) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(e.question, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        if (e.options.isNotEmpty)
          Wrap(spacing: 8, children: [for (final o in e.options) ActionChip(label: Text(o), onPressed: () => widget.onAnswer(o))])
        else
          Row(children: [
            Expanded(child: TextField(controller: _answer, decoration: const InputDecoration(isDense: true, hintText: 'Your answer'))),
            IconButton(
              tooltip: 'Answer',
              onPressed: () {
                final a = _answer.text.trim();
                if (a.isNotEmpty) widget.onAnswer(a);
              },
              icon: const Icon(Icons.send_rounded),
            ),
          ]),
      ]);
}
