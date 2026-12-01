import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/messenger_gateway.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/messenger.dart';
import '../../data/repositories/agent_overlay_repository.dart';
import '../../data/repositories/messenger_repository.dart';
import '../../shared/widgets/app_form.dart';
import '../../shared/widgets/overlay_panels.dart';
import '../../shared/widgets/settings_kit.dart';
import '../../shared/widgets/sky_ui.dart';
import 'login_flow_sheet.dart';
import 'network_tile.dart';
import 'platform_traits.dart';

/// Which messengers are connected, and how to connect more. The list is the
/// gateway's, so a network the server does not run is not offered, and one it
/// cannot run says why. The chats of these accounts are not here: they are in
/// the Chats tab, among everything else.
class MessengersPanel extends StatefulWidget {
  const MessengersPanel({super.key, required this.repo, required this.api, this.agents});
  final MessengerRepository repo;
  final MessengerApi api;
  final AgentApi? agents;

  /// How often an account that is still connecting is asked about again.
  static const settleEvery = Duration(seconds: 3);

  @override
  State<MessengersPanel> createState() => _MessengersPanelState();
}

class _MessengersPanelState extends State<MessengersPanel> {
  Timer? _settle;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_changed);
    unawaited(_load());
    // A bridge says CONNECTING for a while after a sign-in (WhatsApp links the device and
    // then opens its connection). That answer is a moment in time: without asking again the
    // screen would keep it until it is closed and reopened.
    _settle = Timer.periodic(MessengersPanel.settleEvery, (_) => unawaited(_refreshWhileSettling()));
  }

  @override
  void dispose() {
    _settle?.cancel();
    widget.repo.removeListener(_changed);
    super.dispose();
  }

  /// Accounts whose state is still on its way to something final.
  bool get _settling => widget.repo.platforms.any((p) => p.logins.any((l) => l.state == 'CONNECTING' || l.state == 'TRANSIENT_DISCONNECT'));

  Future<void> _refreshWhileSettling() async {
    if (_polling || !mounted || widget.repo.available != true || !_settling) return;
    _polling = true; // one question at a time: a slow bridge must not collect a queue of them
    try {
      await widget.repo.refreshPlatforms();
    } finally {
      _polling = false;
    }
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
    final sure = await confirmAppAction(
      context,
      icon: Icons.link_off_rounded,
      title: 'Disconnect ${l.label}?',
      message: 'Its chats stop appearing in your Chats and ${p.name} will no longer be read or written from here. Nothing is deleted from ${p.name} itself.',
      action: 'Disconnect',
      destructive: true,
    );
    if (!sure || !mounted) return;
    try {
      await widget.api.logout(p.id, l.id);
      await widget.repo.refreshPlatforms();
      await widget.repo.refreshChats();
    } on GatewayException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Color _stateColor(BuildContext context, MessengerLogin l) {
    if (l.needsAttention) return AppColors.dangerOf(context);
    return l.state == 'CONNECTED' ? AppColors.successOf(context) : AppColors.warningOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    if (repo.available == null) return const SettingsLoading();
    if (repo.available == false) {
      return SettingsCard(
        caption: 'Messengers',
        footer: 'Open /_aseman/v1/health on this address: it should answer {"status":"ok"}. If it shows the app\'s own page, this was deployed from app/Dockerfile (the app alone): build the Dockerfile in the repository root. Which networks are on is set with ASEMAN_BRIDGES.',
        child: Column(children: [
          const SettingsEmpty(icon: Icons.cloud_off_rounded, title: 'The messenger gateway did not answer', message: 'Messengers need the Aseman container with its /_aseman/ route.'),
          FilledButton.tonal(key: const ValueKey('retry-gateway'), onPressed: _load, child: const Text('Try again')),
        ]),
      );
    }
    final connected = [for (final p in repo.platforms) if (p.logins.isNotEmpty) p];
    final connectable = [for (final p in repo.platforms) if (p.isUp && p.flows.isNotEmpty) p];
    final unavailable = [for (final p in repo.platforms) if (!p.isUp || p.flows.isEmpty) p];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (connected.isNotEmpty)
        SettingsGroup(
          caption: 'Your accounts',
          footer: 'Their chats are in your Chats tab. Disconnecting deletes nothing from the messenger.',
          children: [
            for (final p in connected)
              for (final l in p.logins)
                NetworkTile(
                  key: ValueKey('login-${p.id}-${l.id}'),
                  network: p.id,
                  title: l.label,
                  subtitle: p.name,
                  status: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 7, height: 7, decoration: BoxDecoration(color: _stateColor(context, l), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(loginStateLabel(l), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _stateColor(context, l))),
                  ]),
                  trailing: AppPopupMenuButton<String>(
                    tooltip: 'Account',
                    icon: const Icon(Icons.more_horiz_rounded),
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
          ],
        ),
      SettingsGroup(
        caption: 'Add a messenger',
        footer: connected.isEmpty ? 'Once connected, a messenger\'s chats appear in your Chats tab beside your agents, people and rooms.' : null,
        children: [
          if (connectable.isEmpty)
            const SettingsEmpty(icon: Icons.forum_outlined, title: 'Nothing to connect yet', message: 'No messenger is turned on on this server.')
          else
            for (final p in connectable)
              NetworkTile(
                key: ValueKey('connect-${p.id}'),
                network: p.id,
                title: p.name,
                subtitle: p.support == 'experimental' && p.reason.isNotEmpty ? p.reason : PlatformTraits.of(p.id).connectHint,
                onTap: () => _connect(p),
                trailing: FilledButton.tonal(
                  onPressed: () => _connect(p),
                  style: FilledButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2)),
                  child: Text(p.logins.isEmpty ? 'Connect' : 'Add'),
                ),
              ),
        ],
      ),
      if (unavailable.isNotEmpty)
        SettingsGroup(
          caption: 'Not available here',
          children: [
            for (final p in unavailable) NetworkTile(key: ValueKey('unavailable-${p.id}'), network: p.id, title: p.name, subtitle: _whyNot(p), dimmed: true),
          ],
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

/// The panel as a page of its own.
class ConnectedMessengersPage extends StatelessWidget {
  const ConnectedMessengersPage({super.key, required this.repo, required this.api, this.agents});
  final MessengerRepository repo;
  final MessengerApi api;
  final AgentApi? agents;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
            children: [
              const SkySectionHeader(title: 'Messengers', subtitle: 'Connect your accounts. Their chats join your Chats tab.', icon: Icons.forum_outlined),
              const SizedBox(height: AppSpacing.md),
              MessengersPanel(repo: repo, api: api, agents: agents),
            ],
          ),
        ),
      );
}
