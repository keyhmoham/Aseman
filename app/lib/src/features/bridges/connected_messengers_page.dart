import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/messenger_gateway.dart';
import '../../data/models/messenger.dart';
import '../../data/repositories/agent_overlay_repository.dart';
import '../../data/repositories/messenger_repository.dart';
import 'bridged_inbox_page.dart';
import 'login_flow_sheet.dart';
import 'platform_traits.dart';

/// Which messengers are connected, and how to connect more. The list is the
/// gateway's, so a network the server does not run is not offered, and one it
/// cannot run says why.
class MessengersPanel extends StatefulWidget {
  const MessengersPanel({super.key, required this.repo, required this.api, this.agents});
  final MessengerRepository repo;
  final MessengerApi api;
  final AgentApi? agents;

  @override
  State<MessengersPanel> createState() => _MessengersPanelState();
}

class _MessengersPanelState extends State<MessengersPanel> {
  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_changed);
    unawaited(_load());
  }

  @override
  void dispose() {
    widget.repo.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    // A gateway that was down a moment ago may be up now: ask again whenever this opens.
    if (widget.repo.available != true) await widget.repo.init();
    if (widget.repo.available == true) await widget.repo.refreshPlatforms();
  }

  Future<void> _connect(MessengerPlatform p) async {
    final ok = await showLoginFlow(context, widget.api, p);
    if (ok) {
      await widget.repo.refreshPlatforms();
      await widget.repo.refreshChats();
    }
  }

  Future<void> _disconnect(MessengerPlatform p, MessengerLogin l) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Disconnect ${l.label}?'),
        content: Text('Its chats stop appearing here and ${p.name} will no longer be read or written. Nothing is deleted from ${p.name} itself.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Disconnect')),
        ],
      ),
    );
    if (sure != true) return;
    try {
      await widget.api.logout(p.id, l.id);
      await widget.repo.refreshPlatforms();
      await widget.repo.refreshChats();
    } on GatewayException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    if (repo.available == null) return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
    if (repo.available == false) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('The messenger gateway on this server did not answer.'),
          const SizedBox(height: 8),
          const Text(
              'Messengers need the Aseman container (with its /_aseman/ route). Open /_aseman/v1/health on this address: it should answer {"status":"ok"}. If it shows the app\'s own page instead, this was deployed from app/Dockerfile (the app alone): build the Dockerfile in the repository root. Which networks are on is set with ASEMAN_BRIDGES.'),
          const SizedBox(height: 12),
          FilledButton.tonal(key: const ValueKey('retry-gateway'), onPressed: _load, child: const Text('Try again')),
        ]),
      );
    }
    final connected = [for (final p in repo.platforms) if (p.logins.isNotEmpty) p];
    final connectable = [for (final p in repo.platforms) if (p.isUp && p.flows.isNotEmpty) p];
    final unavailable = [for (final p in repo.platforms) if (!p.isUp || p.flows.isEmpty) p];
    return ListView(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), children: [
      if (repo.hasAccounts)
        ListTile(
          leading: const Icon(Icons.forum_outlined),
          title: const Text('Open messenger inbox'),
          subtitle: Text('${repo.chats.length} chats'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BridgedInboxPage(repo: repo, api: widget.api, agents: widget.agents))),
        ),
      if (connected.isNotEmpty) const _Heading('Your accounts'),
      for (final p in connected)
        for (final l in p.logins)
          ListTile(
            key: ValueKey('login-${p.id}-${l.id}'),
            leading: PlatformBadge(platform: p.id),
            title: Text(l.label),
            subtitle: Text('${p.name} · ${loginStateLabel(l)}'),
            trailing: PopupMenuButton<String>(
              tooltip: 'Account',
              onSelected: (v) {
                if (v == 'disconnect') unawaited(_disconnect(p, l));
                if (v == 'reconnect') unawaited(_connect(p));
              },
              itemBuilder: (_) => [
                if (l.needsAttention && p.canLogin) const PopupMenuItem(value: 'reconnect', child: Text('Sign in again')),
                const PopupMenuItem(value: 'disconnect', child: Text('Disconnect')),
              ],
            ),
          ),
      const _Heading('Add a messenger'),
      if (connectable.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('None is available to connect on this server yet.')),
      for (final p in connectable)
        ListTile(
          key: ValueKey('connect-${p.id}'),
          leading: PlatformBadge(platform: p.id),
          title: Text(p.name),
          subtitle: Text(p.webview ? 'Signs in through a web page — not supported in this version of the app yet.' : (p.support == 'experimental' && p.reason.isNotEmpty ? p.reason : PlatformTraits.of(p.id).connectHint), maxLines: 3, overflow: TextOverflow.ellipsis),
          trailing: FilledButton.tonal(onPressed: p.webview ? null : () => _connect(p), child: Text(p.logins.isEmpty ? 'Connect' : 'Add another')),
        ),
      if (unavailable.isNotEmpty) const _Heading('Not available here'),
      for (final p in unavailable)
        ListTile(
          key: ValueKey('unavailable-${p.id}'),
          enabled: false,
          leading: Opacity(opacity: .5, child: PlatformBadge(platform: p.id)),
          title: Text(p.name),
          subtitle: Text(_whyNot(p)),
        ),
    ]);
  }

  static String _whyNot(MessengerPlatform p) {
    if (p.state == 'unsupported') return p.reason;
    if (p.state == 'disabled') {
      final needs = p.requires.isEmpty ? '' : ' (needs ${p.requires.join(', ')})';
      return 'Not turned on on this server$needs.';
    }
    if (p.state == 'down') return 'Not responding right now.';
    return p.error.isEmpty ? 'Not available.' : p.error;
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}

/// The panel as a page of its own.
class ConnectedMessengersPage extends StatelessWidget {
  const ConnectedMessengersPage({super.key, required this.repo, required this.api, this.agents});
  final MessengerRepository repo;
  final MessengerApi api;
  final AgentApi? agents;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Connected messengers')),
        body: SingleChildScrollView(child: MessengersPanel(repo: repo, api: api, agents: agents)),
      );
}
