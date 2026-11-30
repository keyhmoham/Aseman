import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/messenger_gateway.dart';
import '../../data/models/messenger.dart';
import '../../data/repositories/agent_overlay_repository.dart';
import '../../data/repositories/messenger_repository.dart';
import 'bridged_chat_page.dart';
import 'platform_traits.dart';

/// Every chat of every connected messenger in one list, newest first, each with
/// its network's badge. A network is a filter, not a different place.
class BridgedInboxPage extends StatefulWidget {
  const BridgedInboxPage({super.key, required this.repo, required this.api, this.agents});
  final MessengerRepository repo;
  final MessengerApi api;
  final AgentApi? agents;

  @override
  State<BridgedInboxPage> createState() => _BridgedInboxPageState();
}

class _BridgedInboxPageState extends State<BridgedInboxPage> {
  String? _filter;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_changed);
    widget.repo.startLive();
    unawaited(widget.repo.refreshPlatforms());
    unawaited(widget.repo.refreshChats());
  }

  @override
  void dispose() {
    widget.repo.removeListener(_changed);
    _search.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  String _name(String id) {
    for (final p in widget.repo.platforms) {
      if (p.id == id) return p.name;
    }
    return id;
  }

  Future<void> _open(BridgedChat c) => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => BridgedChatPage(repo: widget.repo, api: widget.api, chatId: c.id, agents: widget.agents, platformName: _name(c.platform)),
      ));

  Future<void> _newChat() async {
    final options = [for (final p in widget.repo.platforms) if (p.startChat.supported && p.logins.isNotEmpty) p];
    if (options.isEmpty) return;
    final chosen = await showDialog<({MessengerPlatform platform, String login, String who})>(
      context: context,
      builder: (_) => _NewChatDialog(platforms: options),
    );
    if (chosen == null || !mounted) return;
    try {
      final id = await widget.api.startDm(chosen.platform.id, chosen.login, chosen.who);
      await widget.repo.refreshChats();
      if (!mounted) return;
      final chat = widget.repo.chat(id);
      if (chat != null) {
        await _open(chat);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('The chat was made. It will appear in a moment.')));
      }
    } on GatewayException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final platformsWithChats = {for (final c in repo.chats) c.platform};
    final q = _search.text.trim().toLowerCase();
    final chats = [
      for (final c in repo.chats)
        if ((_filter == null || c.platform == _filter) && (q.isEmpty || c.title.toLowerCase().contains(q))) c
    ];
    final canStart = repo.platforms.any((p) => p.startChat.supported && p.logins.isNotEmpty);
    return Scaffold(
      appBar: AppBar(title: const Text('Messengers')),
      floatingActionButton: canStart ? FloatingActionButton(tooltip: 'New chat', onPressed: _newChat, child: const Icon(Icons.edit_square)) : null,
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: TextField(controller: _search, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search chats', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22))))),
        ),
        if (platformsWithChats.length > 1)
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
              Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: const Text('All'), selected: _filter == null, onSelected: (_) => setState(() => _filter = null))),
              for (final id in platformsWithChats)
                Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(_name(id)), selected: _filter == id, onSelected: (_) => setState(() => _filter = _filter == id ? null : id))),
            ]),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: repo.refreshChats,
            child: chats.isEmpty
                ? ListView(children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(child: Text(repo.loadingChats ? 'Loading…' : (repo.error ?? (repo.hasAccounts ? 'No chats yet.' : 'Connect a messenger in Settings to see its chats here.')), textAlign: TextAlign.center)),
                    ),
                  ])
                : ListView.builder(itemCount: chats.length, itemBuilder: (context, i) => _ChatTile(chat: chats[i], platformName: _name(chats[i].platform), onTap: () => _open(chats[i]))),
          ),
        ),
      ]),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.chat, required this.platformName, required this.onTap});
  final BridgedChat chat;
  final String platformName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final last = chat.last;
    final preview = last == null
        ? ''
        : (last.redacted ? 'Message deleted' : (last.body.isNotEmpty ? last.body : '[${last.kind}]'));
    return ListTile(
      key: ValueKey('chat-${chat.id}'),
      leading: Stack(clipBehavior: Clip.none, children: [
        CircleAvatar(child: Text(chat.title.isEmpty ? '?' : chat.title.characters.first.toUpperCase())),
        Positioned(right: -4, bottom: -4, child: PlatformBadge(platform: chat.platform, size: 18)),
      ]),
      title: Text(chat.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(last == null ? platformName : '${last.sender.me ? 'You: ' : (chat.kind == 'dm' ? '' : '${last.sender.name}: ')}$preview', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
        if (last != null) Text(_ago(last.at), style: Theme.of(context).textTheme.bodySmall),
        if (chat.unread > 0) Badge(label: Text('${chat.unread}')),
      ]),
      onTap: onTap,
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    return '${d.inDays}d';
  }
}

class _NewChatDialog extends StatefulWidget {
  const _NewChatDialog({required this.platforms});
  final List<MessengerPlatform> platforms;
  @override
  State<_NewChatDialog> createState() => _NewChatDialogState();
}

class _NewChatDialogState extends State<_NewChatDialog> {
  late MessengerPlatform _platform = widget.platforms.first;
  late String _login = _platform.logins.first.id;
  final _who = TextEditingController();

  @override
  void dispose() {
    _who.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = _platform.startChat;
    return AlertDialog(
      title: const Text('New chat'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (widget.platforms.length > 1)
          DropdownButtonFormField<String>(
            initialValue: _platform.id,
            decoration: const InputDecoration(labelText: 'Network'),
            items: [for (final p in widget.platforms) DropdownMenuItem(value: p.id, child: Text(p.name))],
            onChanged: (v) => setState(() {
              _platform = widget.platforms.firstWhere((p) => p.id == v);
              _login = _platform.logins.first.id;
            }),
          ),
        if (_platform.logins.length > 1)
          DropdownButtonFormField<String>(
            initialValue: _login,
            decoration: const InputDecoration(labelText: 'Account'),
            items: [for (final l in _platform.logins) DropdownMenuItem(value: l.id, child: Text(l.label))],
            onChanged: (v) => setState(() => _login = v ?? _login),
          ),
        TextField(
          controller: _who,
          autofocus: true,
          keyboardType: PlatformTraits.of(_platform.id).identifierKeyboard,
          decoration: InputDecoration(labelText: info.hint.isEmpty ? 'Who?' : info.hint, hintText: info.example),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, (platform: _platform, login: _login, who: _who.text.trim())), child: const Text('Start')),
      ],
    );
  }
}
