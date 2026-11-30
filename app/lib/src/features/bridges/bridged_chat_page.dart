import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/messenger_gateway.dart';
import '../../data/models/messenger.dart';
import '../../data/repositories/agent_overlay_repository.dart';
import '../../data/repositories/messenger_repository.dart';
import 'agent_widgets.dart';
import 'platform_traits.dart';

/// One chat of a connected messenger.
///
/// Two things sit in the same scroll and are told apart at a glance: the chat's
/// own bubbles (what the network has, and what the person sends there), and the
/// agent cards (what the person asked their agents, kept by Decillion and never
/// sent). Two buttons, never one: **Send** goes to the network, **Ask agent**
/// goes to the person's agents.
class BridgedChatPage extends StatefulWidget {
  const BridgedChatPage({super.key, required this.repo, required this.api, required this.chatId, this.agents, this.platformName});
  final MessengerRepository repo;
  final MessengerApi api;
  final String chatId;

  /// Null hides everything about agents.
  final AgentApi? agents;
  final String? platformName;

  @override
  State<BridgedChatPage> createState() => _BridgedChatPageState();
}

sealed class _Item {
  int get time;
}

class _Msg extends _Item {
  _Msg(this.m);
  final BridgedMessage m;
  @override
  int get time => m.ts;
}

class _Ask extends _Item {
  _Ask(this.e);
  final AgentExchange e;
  @override
  int get time => e.startedAt.millisecondsSinceEpoch;
}

class _BridgedChatPageState extends State<BridgedChatPage> {
  final _composer = TextEditingController();
  final _scroll = ScrollController();
  AgentChatController? _agent;
  BridgedMessage? _replyTo;
  BridgedMessage? _editing;
  bool _sending = false;

  BridgedChat? get _chat => widget.repo.chat(widget.chatId);

  String get _platformName {
    final chat = _chat;
    if (widget.platformName != null) return widget.platformName!;
    for (final p in widget.repo.platforms) {
      if (p.id == chat?.platform) return p.name;
    }
    return chat?.platform ?? 'the chat';
  }

  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_changed);
    widget.repo.watch(widget.chatId);
    unawaited(widget.repo.openChat(widget.chatId));
    final chat = _chat;
    final agents = widget.agents;
    if (agents != null && chat != null) {
      _agent = AgentChatController(agents, platform: chat.platform, chatId: chat.id)..addListener(_changed);
      unawaited(_agent!.load());
    }
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
        unawaited(widget.repo.loadOlder(widget.chatId));
      }
    });
  }

  @override
  void dispose() {
    widget.repo.removeListener(_changed);
    widget.repo.watch(null);
    _agent?.dispose();
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _send() async {
    final text = _composer.text.trim();
    final chat = _chat;
    if (text.isEmpty || chat == null || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.repo.send(chat.id, text, replyTo: _replyTo?.id ?? '', editOf: _editing?.id ?? '');
      _composer.clear();
      setState(() {
        _replyTo = null;
        _editing = null;
      });
    } on GatewayException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _ask({Set<String>? only, String? initial}) async {
    final chat = _chat;
    final agent = _agent;
    if (chat == null || agent == null) return;
    if (!chat.agentAccess) {
      final ok = await showAgentConsent(context, platformName: _platformName, chatTitle: chat.title);
      if (!ok || !mounted) return;
      try {
        await widget.repo.setAgentAccess(chat.id, true);
      } on GatewayException catch (e) {
        _snack(e.message);
        return;
      }
    }
    if (!mounted) return;
    final choice = await showAskAgentSheet(context,
        platformName: _platformName, agents: agent.choices, initial: initial, selectedCount: only?.length);
    if (choice == null) return;
    final messages = widget.repo.messagesOf(chat.id);
    final context0 = agentContextFor(chat, _platformName, messages, only: choice.onlySelected ? only : null);
    final n = (context0['messages'] as List).length;
    await agent.ask(choice.instruction, context0,
        agent: choice.agent, computer: choice.computer, about: choice.onlySelected ? '$n selected' : 'the latest $n messages');
    if (agent.error != null && mounted) _snack(agent.error!);
  }

  Future<void> _revoke() async {
    final chat = _chat;
    if (chat == null) return;
    await widget.repo.setAgentAccess(chat.id, false);
    if (mounted) _snack('Your agents can no longer read this chat.');
  }

  Future<void> _sendAsMe(String text) async {
    final chat = _chat;
    if (chat == null) return;
    try {
      await widget.repo.send(chat.id, text);
    } on GatewayException catch (e) {
      _snack(e.message);
    }
  }

  List<_Item> _items() {
    final out = <_Item>[
      for (final m in widget.repo.messagesOf(widget.chatId)) _Msg(m),
      if (_agent != null) for (final e in _agent!.exchanges) _Ask(e),
    ]..sort((a, b) => a.time.compareTo(b.time));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final chat = _chat;
    if (chat == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('This chat is not available.')));
    }
    final items = _items();
    final typing = widget.repo.typingIn(chat.id);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          PlatformBadge(platform: chat.platform, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(chat.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(typing.isNotEmpty ? '${typing.join(', ')} typing…' : _platformName, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]),
        actions: [
          if (_agent != null)
            PopupMenuButton<String>(
              tooltip: 'Agents',
              icon: Icon(chat.agentAccess ? Icons.auto_awesome_rounded : Icons.auto_awesome_outlined),
              onSelected: (v) {
                if (v == 'revoke') unawaited(_revoke());
                if (v == 'clear') unawaited(_agent!.clear());
              },
              itemBuilder: (_) => [
                PopupMenuItem(enabled: false, child: Text(chat.agentAccess ? 'Your agents may read this chat' : 'Agents have no access to this chat')),
                if (chat.agentAccess) const PopupMenuItem(value: 'revoke', child: Text('Stop agents reading this chat')),
                if ((_agent?.exchanges.isNotEmpty ?? false)) const PopupMenuItem(value: 'clear', child: Text('Clear what I asked agents here')),
              ],
            ),
        ],
      ),
      body: Column(children: [
        if (chat.request) const _Banner('This is a message request. Nothing is sent until you reply.'),
        Expanded(
          child: items.isEmpty
              ? Center(child: Text(widget.repo.error ?? 'No messages yet.'))
              : ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final item = items[items.length - 1 - i];
                    switch (item) {
                      case _Ask(:final e):
                        return AgentExchangeCard(
                          exchange: e,
                          platformName: _platformName,
                          onCancel: () => unawaited(_agent!.cancel(e)),
                          onAnswer: (a) => unawaited(_agent!.answer(e, a)),
                          onUseAsDraft: (t) => setState(() => _composer.text = t),
                          onSendAsMe: _sendAsMe,
                        );
                      case _Msg(:final m):
                        return _Bubble(
                          key: ValueKey('msg-${m.id}'),
                          message: m,
                          chat: chat,
                          api: widget.api,
                          replied: widget.repo.messagesOf(chat.id).where((x) => x.id == m.replyTo).firstOrNull,
                          onActions: () => _messageActions(m, chat),
                        );
                    }
                  },
                ),
        ),
        _composerBar(chat),
      ]),
    );
  }

  Widget _composerBar(BridgedChat chat) {
    final scheme = Theme.of(context).colorScheme;
    final max = chat.caps.maxText;
    return SafeArea(
      top: false,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_replyTo != null || _editing != null)
          Container(
            color: scheme.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              Icon(_editing != null ? Icons.edit_rounded : Icons.reply_rounded, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(_editing != null ? 'Editing: ${_editing!.body}' : 'Replying to ${_replyTo!.sender.name}: ${_replyTo!.body}', maxLines: 1, overflow: TextOverflow.ellipsis)),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                        _replyTo = null;
                        _editing = null;
                      }),
                  icon: const Icon(Icons.close_rounded, size: 18)),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (_agent != null)
              IconButton.filledTonal(
                key: const ValueKey('ask-agent'),
                tooltip: 'Ask an agent (only you see this)',
                onPressed: _ask,
                icon: const Icon(Icons.auto_awesome_rounded),
                style: IconButton.styleFrom(backgroundColor: scheme.tertiaryContainer, foregroundColor: scheme.onTertiaryContainer),
              ),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                key: const ValueKey('composer'),
                controller: _composer,
                minLines: 1,
                maxLines: 5,
                maxLength: max > 0 ? max : null,
                buildCounter: max > 0 ? null : (_, {required currentLength, required isFocused, maxLength}) => null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
                  hintText: 'Message $_platformName',
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              key: const ValueKey('send'),
              tooltip: 'Send to $_platformName',
              onPressed: _sending ? null : _send,
              icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
            ),
          ]),
        ),
      ]),
    );
  }

  void _messageActions(BridgedMessage m, BridgedChat chat) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (chat.caps.reaction)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(spacing: 4, children: [
                for (final e in const ['👍', '❤️', '😂', '😮', '😢', '🙏'])
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      final mine = m.reactions.any((r) => r.key == e && r.mine);
                      unawaited(widget.repo.react(chat.id, m.id, e, on: !mine).catchError((Object err) => _snack(err is GatewayException ? err.message : '$err')));
                    },
                    child: Text(e, style: const TextStyle(fontSize: 24)),
                  ),
              ]),
            ),
          if (chat.caps.reply)
            ListTile(leading: const Icon(Icons.reply_rounded), title: const Text('Reply'), onTap: () {
              Navigator.pop(ctx);
              setState(() => _replyTo = m);
            }),
          if (m.body.isNotEmpty) ListTile(leading: const Icon(Icons.copy_rounded), title: const Text('Copy'), onTap: () {
            Navigator.pop(ctx);
            Clipboard.setData(ClipboardData(text: m.body));
          }),
          if (m.sender.me && chat.caps.edit && m.kind == 'text' && !m.redacted)
            ListTile(leading: const Icon(Icons.edit_rounded), title: const Text('Edit'), onTap: () {
              Navigator.pop(ctx);
              setState(() {
                _editing = m;
                _composer.text = m.body;
              });
            }),
          if (m.sender.me && chat.caps.delete && !m.redacted)
            ListTile(leading: const Icon(Icons.delete_outline_rounded), title: const Text('Delete'), onTap: () {
              Navigator.pop(ctx);
              unawaited(widget.repo.deleteMessage(chat.id, m.id).catchError((Object err) => _snack(err is GatewayException ? err.message : '$err')));
            }),
          if (_agent != null && !m.redacted)
            ListTile(
              key: const ValueKey('ask-about-this'),
              leading: const Icon(Icons.auto_awesome_rounded),
              title: const Text('Ask an agent about this'),
              subtitle: const Text('Only you see the answer'),
              onTap: () {
                Navigator.pop(ctx);
                unawaited(_ask(only: {m.id}));
              },
            ),
        ]),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: Theme.of(context).colorScheme.secondaryContainer,
        padding: const EdgeInsets.all(8),
        child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSecondaryContainer)),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message, required this.chat, required this.api, required this.onActions, this.replied});
  final BridgedMessage message;
  final BridgedChat chat;
  final MessengerApi api;
  final BridgedMessage? replied;
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final scheme = Theme.of(context).colorScheme;
    final mine = m.sender.me;
    final bg = mine ? scheme.primaryContainer : scheme.surfaceContainerHighest;
    final fg = mine ? scheme.onPrimaryContainer : scheme.onSurface;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onActions,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (!mine && chat.kind != 'dm') Text(m.sender.name, style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700, fontSize: 12)),
              if (replied != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(border: Border(left: BorderSide(color: scheme.primary, width: 3))),
                  child: Text('${replied!.sender.name}: ${replied!.body}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg.withValues(alpha: .7), fontSize: 12)),
                ),
              if (m.redacted)
                Text('This message was deleted', style: TextStyle(color: fg.withValues(alpha: .6), fontStyle: FontStyle.italic))
              else ...[
                if (m.media != null) _MediaView(media: m.media!, kind: m.kind, api: api),
                if (m.location.isNotEmpty) Text('📍 ${m.location}', style: TextStyle(color: fg)),
                if (m.body.isNotEmpty && !(m.media != null && m.body == m.media!.name)) Text(m.body, style: TextStyle(color: fg)),
              ],
              const SizedBox(height: 2),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_time(m.at), style: TextStyle(color: fg.withValues(alpha: .55), fontSize: 10)),
                if (m.edited) Text(' · edited', style: TextStyle(color: fg.withValues(alpha: .55), fontSize: 10)),
              ]),
              if (m.reactions.isNotEmpty)
                Wrap(spacing: 4, children: [
                  for (final r in m.reactions)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      backgroundColor: r.mine ? scheme.primary.withValues(alpha: .2) : null,
                      label: Text('${r.key}${r.count > 1 ? ' ${r.count}' : ''}', style: const TextStyle(fontSize: 12)),
                    ),
                ]),
            ]),
          ),
        ),
      ),
    );
  }

  static String _time(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _MediaView extends StatefulWidget {
  const _MediaView({required this.media, required this.kind, required this.api});
  final BridgedMedia media;
  final String kind;
  final MessengerApi api;
  @override
  State<_MediaView> createState() => _MediaViewState();
}

class _MediaViewState extends State<_MediaView> {
  late final Future<String> _url = widget.api.mediaUrl(widget.media.url);

  @override
  Widget build(BuildContext context) {
    final m = widget.media;
    final isImage = (m.mime.startsWith('image/') && m.mime != 'image/svg+xml') || widget.kind == 'sticker' || widget.kind == 'image';
    if (isImage) {
      return FutureBuilder<String>(
        future: _url,
        builder: (context, snap) {
          if (!snap.hasData) return SizedBox(width: 160, height: m.height > 0 && m.width > 0 ? 160 * m.height / m.width : 120, child: const Center(child: CircularProgressIndicator(strokeWidth: 2)));
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(snap.data!, width: 220, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.broken_image_outlined))),
          );
        },
      );
    }
    final icon = switch (widget.kind) { 'audio' => m.voice ? Icons.mic_rounded : Icons.audiotrack_rounded, 'video' => Icons.videocam_rounded, _ => Icons.insert_drive_file_rounded };
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon),
        const SizedBox(width: 8),
        Flexible(child: Text(m.name.isEmpty ? widget.kind : m.name, overflow: TextOverflow.ellipsis)),
        if (m.size > 0) Text('  ${_size(m.size)}', style: const TextStyle(fontSize: 11)),
      ]),
    );
  }

  static String _size(int b) => b >= 1 << 20 ? '${(b / (1 << 20)).toStringAsFixed(1)} MB' : '${(b / 1024).ceil()} KB';
}
