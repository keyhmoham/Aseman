import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_chrome.dart';
import '../../data/repositories/agent_overlay_repository.dart';
import '../../shared/widgets/app_form.dart';
import '../../shared/widgets/app_inputs.dart';
import 'agent_reply.dart';
import 'reply_blocks.dart';

/// The words the app uses wherever an agent's work appears next to a chat. They
/// say the one thing that must never be in doubt: it stays with the person.
String onlyYouNotice(String platformName) => 'Only visible to you — not sent to $platformName';

/// Asks to let the person's agents read a chat. Returns true when allowed.
Future<bool> showAgentConsent(BuildContext context, {required String platformName, required String chatTitle}) async {
  final ok = await showAppForm<bool>(
    context,
    Builder(
      builder: (ctx) => AppFormFrame(
        icon: Icons.lock_person_outlined,
        title: 'Let your agents read this chat?',
        subtitle: 'When you ask an agent about "$chatTitle", the messages you choose are sent to your Decillion to be read and answered.',
        submit: 'Allow for this chat',
        onSubmit: () => Navigator.pop(ctx, true),
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _bullet(ctx, Icons.touch_app_outlined, 'Only when you ask. Agents do not read this chat on their own.'),
            _bullet(ctx, Icons.visibility_off_outlined, 'What they write stays with you. It is never sent to $platformName or to anyone in this chat.'),
            _bullet(ctx, Icons.send_outlined, 'Sending something is always your own, separate action.'),
            _bullet(ctx, Icons.toggle_off_outlined, 'You can turn this off for this chat at any time.'),
          ]),
        ],
      ),
    ),
  );
  return ok ?? false;
}

Widget _bullet(BuildContext context, IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.4))),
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
  return showAppForm<AskChoice>(
    context,
    _AskSheet(platformName: platformName, agents: agents, initial: initial, selectedCount: selectedCount),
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
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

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
    return AppFormFrame(
      icon: Icons.auto_awesome_rounded,
      title: 'Ask an agent',
      subtitle: onlyYouNotice(widget.platformName),
      submit: 'Ask',
      onSubmit: _text.text.trim().isEmpty ? null : _go,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (widget.selectedCount != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Chip(avatar: const Icon(Icons.check_rounded, size: 16), label: Text('About ${widget.selectedCount == 1 ? 'the message you chose' : '${widget.selectedCount} messages'}')),
            ),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final q in quickAsks) ActionChip(label: Text(q.$1), onPressed: () => setState(() => _text.text = q.$2)),
          ]),
          const SizedBox(height: 14),
          const AppFieldLabel('What should it do?'),
          TextField(controller: _text, minLines: 2, maxLines: 6, autofocus: true, textInputAction: TextInputAction.newline, decoration: const InputDecoration(hintText: 'Ask anything about this conversation')),
        ]),
        if (widget.agents.length > 1)
          AppChoiceField<String>(
            label: 'Agent',
            value: _agent,
            choices: [for (final a in widget.agents) AppChoice(a.id, a.kind == 'brain' ? 'Decillion (yours)' : a.name)],
            onChanged: (v) => setState(() => _agent = v),
          ),
        AppSwitchCard(
          icon: Icons.computer_outlined,
          title: 'Use my computer',
          subtitle: 'Lets it run code and open files on your personal computer.',
          value: _computer,
          onChanged: (v) => setState(() => _computer = v),
        ),
      ],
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
    this.host = const AgentRichHost(),
    this.latest = false,
    this.onFollowUp,
  });
  final AgentExchange exchange;
  final String platformName;
  final VoidCallback onCancel;
  final void Function(String answer) onAnswer;

  /// Puts the answer in the composer for the person to edit. Sends nothing.
  final void Function(String text) onUseAsDraft;

  /// Sends the answer to the chat, as the person. Only after they confirm.
  final Future<void> Function(String text) onSendAsMe;

  /// How the reply reaches the node's features (AG-UI actions, files, pages).
  final AgentRichHost host;

  /// The newest exchange: the answers its reply offers are shown, and only here.
  final bool latest;

  /// A card of the reply answered, or an offered answer tapped: asks the agent again, in the
  /// same thread. Never sends anything to the network.
  final void Function(String text)? onFollowUp;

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
    final ok = await confirmAppAction(
      context,
      icon: Icons.send_rounded,
      title: 'Send to ${widget.platformName} as you?',
      message: 'This will be sent now, and the people in this chat will see it as your message:\n\n“$text”',
      action: 'Send',
    );
    if (ok) await widget.onSendAsMe(text);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exchange;
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 12);
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: (MediaQuery.sizeOf(context).width * .92).clamp(260.0, 620.0)),
        child: Container(
          key: ValueKey('agent-${e.runId}'),
          margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs, horizontal: AppSpacing.sm),
          padding: ThemeChrome.chatBubblePadding(context),
          // The pack's own bubble, in its agent tint: never mistaken for a message that was sent.
          decoration: ThemeChrome.chatBubble(context, mine: false, agent: true),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(child: Text(onlyYouNotice(widget.platformName), style: muted.copyWith(fontWeight: FontWeight.w600))),
              if (e.working) IconButton(tooltip: 'Stop', visualDensity: VisualDensity.compact, onPressed: widget.onCancel, icon: const Icon(Icons.stop_circle_outlined, size: 20)),
            ]),
            const SizedBox(height: AppSpacing.xs),
            Text('You asked${e.agentName.isEmpty ? '' : ' ${e.agentName}'}${e.about.isEmpty ? '' : ' · ${e.about}'}', style: muted),
            Text(e.instruction, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.xs),
            if (e.working) Row(children: [const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), const SizedBox(width: 8), Text('Working…', style: muted)]),
            if (e.waitingForPerson) _question(context, e),
            if (e.status == 'failed' || e.status == 'blocked') Text(e.error.isEmpty ? 'This did not finish.' : e.error, style: TextStyle(color: scheme.error)),
            if (e.status == 'cancelled') Text('Stopped.', style: muted),
            if (e.reply.isNotEmpty) ...[
              SelectionArea(child: AgentReplyView(key: ValueKey('reply-${e.runId}'), reply: e.reply, id: e.runId, host: widget.host, showReplies: widget.latest && e.finished, onFollowUp: widget.onFollowUp)),
              // What can be copied or sent is the reply's words: never its cards of JSON.
              if (_text(e).isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xxs, children: [
                  OutlinedButton.icon(
                    onPressed: () => Clipboard.setData(ClipboardData(text: _text(e))),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('use-as-draft'),
                    onPressed: () => widget.onUseAsDraft(_text(e)),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Use as draft'),
                  ),
                  FilledButton.tonalIcon(
                    key: const ValueKey('send-as-me'),
                    onPressed: () => _confirmSend(_text(e)),
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Send as me…'),
                  ),
                ]),
              ],
            ],
            if (e.files.isNotEmpty && widget.host.service != null) ...[
              const SizedBox(height: AppSpacing.xs),
              AgentFiles(ids: e.files, host: widget.host),
            ],
          ]),
        ),
      ),
    );
  }

  static String _text(AgentExchange e) => agentReplyText(e.reply);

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
