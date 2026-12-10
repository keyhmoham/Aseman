import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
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
    final sure = await confirmAppAction(
      context,
      icon: Icons.link_off_rounded,
      title: context.l10n.disconnect(l.label),
      message: context.l10n.itsChatsStopAppearingInYour(p.name, p.name),
      action: context.l10n.disconnect2,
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
        caption: context.l10n.messengers,
        footer: context.l10n.openBuddyV1HealthOnThis,
        child: Column(children: [
          SettingsEmpty(icon: Icons.cloud_off_rounded, title: context.l10n.theMessengerGatewayDidNotAnswer, message: context.l10n.messengersNeedTheBuddyContainerWith),
          FilledButton.tonal(key: const ValueKey('retry-gateway'), onPressed: _load, child: Text(context.l10n.tryAgain)),
        ]),
      );
    }
    final connected = [for (final p in repo.platforms) if (p.logins.isNotEmpty) p];
    final connectable = [for (final p in repo.platforms) if (p.isUp && p.flows.isNotEmpty) p];
    final unavailable = [for (final p in repo.platforms) if (!p.isUp || p.flows.isEmpty) p];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (connected.isNotEmpty)
        SettingsGroup(
          caption: context.l10n.yourAccounts,
          footer: context.l10n.theirChatsAreInYourChats,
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
                    tooltip: context.l10n.account,
                    icon: const Icon(Icons.more_horiz_rounded),
                    onSelected: (v) {
                      if (v == 'disconnect') unawaited(_disconnect(p, l));
                      if (v == 'reconnect') unawaited(_connect(p));
                    },
                    itemBuilder: (_) => [
                      if (l.needsAttention && p.canLogin) PopupMenuItem(value: 'reconnect', child: Text(context.l10n.signInAgain)),
                      PopupMenuItem(value: 'disconnect', child: Text(context.l10n.disconnect2)),
                    ],
                  ),
                ),
          ],
        ),
      SettingsGroup(
        caption: context.l10n.addAMessenger,
        footer: connected.isEmpty ? context.l10n.onceConnectedAMessengerSChats : null,
        children: [
          if (connectable.isEmpty)
            SettingsEmpty(icon: Icons.forum_outlined, title: context.l10n.nothingToConnectYet, message: context.l10n.noMessengerIsTurnedOnOn)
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
                  child: Text(p.logins.isEmpty ? context.l10n.connect : context.l10n.add2),
                ),
              ),
        ],
      ),
      if (unavailable.isNotEmpty)
        SettingsGroup(
          caption: context.l10n.notAvailableHere,
          children: [
            for (final p in unavailable) NetworkTile(key: ValueKey('unavailable-${p.id}'), network: p.id, title: p.name, subtitle: _whyNot(p), dimmed: true),
          ],
        ),
    ]);
  }

  static String _whyNot(MessengerPlatform p) {
    if (p.state == 'unsupported') return p.reason;
    if (p.state == 'disabled') {
      final needs = p.requires.isEmpty ? '' : appL10n.needs(p.requires.join(', '));
      return appL10n.notTurnedOnOnThisServer(needs);
    }
    if (p.state == 'down') return appL10n.notRespondingRightNow;
    return p.error.isEmpty ? appL10n.notAvailable : p.error;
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
              SkySectionHeader(title: context.l10n.messengers, subtitle: context.l10n.connectYourAccountsTheirChatsJoin, icon: Icons.forum_outlined),
              const SizedBox(height: AppSpacing.md),
              MessengersPanel(repo: repo, api: api, agents: agents),
            ],
          ),
        ),
      );
}
