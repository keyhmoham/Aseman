import 'package:flutter/material.dart';

import '../../app.dart' show BuddyApp;
import '../../app_dependencies.dart';
import '../../core/deferred/deferred_loader.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_shape.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/shell_layout.dart';
import '../../core/theme/shell_layout_builder.dart';
import '../../core/theme/theme_chrome.dart';
import '../../core/theme/theme_ui_spec.dart';
import '../../data/models/bot.dart' show Wallet;
import '../../features/account/presentation/account_panel.dart';
import '../../features/admin/presentation/admin_screen.dart' deferred as admin;
import '../../features/developer/presentation/developer_console.dart'
    deferred as developer;
import '../../features/market/presentation/bots_store_screen.dart'
    deferred as market;
import '../../features/settings/presentation/settings_screen.dart'
    deferred as settings_ui;
import '../../features/settings/presentation/widgets/devices_panel.dart'
    deferred as devices_ui;
import 'avatar_editor.dart';
import 'overlay_panels.dart';
import 'settings_kit.dart' show shortAccountId;
import 'sky_ui.dart';
import 'theme_slot_host.dart';

// The menu's screens load on first use, each once (DeferredLoader).
final _store = DeferredLoader(() => market.loadLibrary());
final _developerConsole = DeferredLoader(() => developer.loadLibrary());
final _adminConsole = DeferredLoader(() => admin.loadLibrary());
final _settingsScreen = DeferredLoader(() => settings_ui.loadLibrary());
final _devicesPanel = DeferredLoader(() => devices_ui.loadLibrary());

/// Loads the profile menu's screens (store, developer console, admin
/// console, settings, devices).
Future<void> loadProfileScreens() async {
  await Future.wait([
    for (final loader in [
      _store,
      _developerConsole,
      _adminConsole,
      _settingsScreen,
      _devicesPanel,
    ])
      loader.ensure() ?? Future<void>.value(),
  ]);
}

enum ProfileAction {
  store,
  wallet,
  devices,
  developer,
  admin,
  settings,
  logout,
}

/// Opens the profile menu. On desktop it is a small menu of the shortcuts
/// Settings does not cover (wallet, developer API, and admin API), pinned to
/// [anchor] when that is the control that opened it. On phones outside Home
/// it is a bottom sheet. Home's phone shell shows the same body as the third
/// tab ("You") instead. Chats stay on the home Chats tab — the menu has no
/// Messages shortcut.
Future<void> showProfileMenu(
  BuildContext context,
  AppDependencies dependencies, {
  BuildContext? anchor,
}) async {
  final compact = MediaQuery.sizeOf(context).width < Breakpoints.expanded;
  final ProfileAction? action;
  if (!compact) {
    action = await showAppPicker<ProfileAction>(
      context: context,
      anchor: anchor,
      maxWidth: 248,
      maxHeight: 280,
      builder: (menuContext) => _DesktopAccountMenu(
        showAdmin: dependencies.sessionController.isAdmin,
        onSelect: (a) => Navigator.pop(menuContext, a),
      ),
    );
    if (action != null) {
      await dispatchProfileAction(context, dependencies, action);
    }
    return;
  }
  action = await showAppSheet<ProfileAction>(
    context,
    ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .92,
      ),
      child: SingleChildScrollView(
        child: Builder(
          builder: (sheetContext) {
            return ProfileMenuBody(
              dependencies: dependencies,
              showAdmin: dependencies.sessionController.isAdmin,
              onSelect: (a) => Navigator.pop(sheetContext, a),
            );
          },
        ),
      ),
    ),
    isScrollControlled: true,
  );
  if (action != null) {
    await dispatchProfileAction(context, dependencies, action);
  }
}

/// Shortcuts that stay on the desktop account button. Store, devices,
/// settings and sign-out live in the Settings tab.
class _DesktopAccountMenu extends StatelessWidget {
  const _DesktopAccountMenu({required this.showAdmin, required this.onSelect});

  final bool showAdmin;
  final ValueChanged<ProfileAction> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = <({ProfileAction action, IconData icon, String label})>[
      (
        action: ProfileAction.wallet,
        icon: Icons.account_balance_wallet_rounded,
        label: appL10n.data('Wallet'),
      ),
      (
        action: ProfileAction.developer,
        icon: Icons.api_rounded,
        label: appL10n.data('Developer API'),
      ),
      if (showAdmin)
        (
          action: ProfileAction.admin,
          icon: Icons.admin_panel_settings_rounded,
          label: appL10n.data('Admin API'),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in items)
            _AccountShortcut(
              icon: item.icon,
              label: item.label,
              onTap: () => onSelect(item.action),
            ),
        ],
      ),
    );
  }
}

class _AccountShortcut extends StatelessWidget {
  const _AccountShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          hoverColor: scheme.primary.withValues(alpha: .06),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 10, 8),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.1,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Prefer the app navigator — You-tab builder contexts can be deactivated
/// while a deferred library loads (theme sync rebuilds the shell).
BuildContext? _navContext(BuildContext fallback) {
  final nav = BuddyApp.navigatorKey.currentContext;
  if (nav != null && nav.mounted) return nav;
  return fallback.mounted ? fallback : null;
}

Future<void> dispatchProfileAction(
  BuildContext context,
  AppDependencies dependencies,
  ProfileAction action,
) async {
  try {
    switch (action) {
      case ProfileAction.store:
        await _store.ensure();
        final ctx = _navContext(context);
        if (ctx == null) return;
        await market.showBotsStore(ctx, dependencies);
        return;
      case ProfileAction.wallet:
        final ctx = _navContext(context);
        if (ctx == null) return;
        await showAccountPanel(ctx, dependencies, AccountArea.wallet);
        return;
      case ProfileAction.devices:
        await _devicesPanel.ensure();
        final ctx = _navContext(context);
        if (ctx == null) return;
        await devices_ui.showDevicesPanel(ctx, dependencies);
        return;
      case ProfileAction.developer:
        await _developerConsole.ensure();
        final ctx = _navContext(context);
        if (ctx == null) return;
        await Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                developer.DeveloperConsole(service: dependencies.service),
          ),
        );
        return;
      case ProfileAction.admin:
        await _adminConsole.ensure();
        final ctx = _navContext(context);
        if (ctx == null) return;
        await Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) => admin.AdminScreen(dependencies: dependencies),
          ),
        );
        return;
      case ProfileAction.settings:
        await _settingsScreen.ensure();
        final ctx = _navContext(context);
        if (ctx == null) return;
        await Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                settings_ui.SettingsScreen(dependencies: dependencies),
          ),
        );
        return;
      case ProfileAction.logout:
        await dependencies.sessionController.logout();
        return;
    }
  } catch (e) {
    final ctx = _navContext(context);
    if (ctx == null) return;
    ScaffoldMessenger.of(
      ctx,
    ).showSnackBar(SnackBar(content: Text(context.l10n.couldnTOpen(e))));
  }
}

/// Profile menu body: identity masthead, two feature stages (Store + Wallet),
/// then a quiet list for the rest — no raw icon grid. Settings lives only on
/// the masthead icon (no duplicate list row).
class ProfileMenuBody extends StatelessWidget {
  const ProfileMenuBody({
    super.key,
    required this.dependencies,
    required this.showAdmin,
    required this.onSelect,
  });

  final AppDependencies dependencies;
  final bool showAdmin;
  final ValueChanged<ProfileAction> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final session = dependencies.sessionController.session;
    final handle = session?.handle ?? 'guest';
    final initials = handle.isEmpty ? '?' : handle[0].toUpperCase();
    final entries = profileEntriesOf(context).toSet();
    final showStore = entries.contains(FeatureSlots.profileStore);
    final showWallet = entries.contains(FeatureSlots.profileWallet);
    final showSettings = entries.contains(FeatureSlots.profileSettings);
    final showAdminEntry =
        showAdmin && entries.contains(FeatureSlots.profileAdmin);
    final islands = themeUiOf(context).islandsFor(ThemeIslandPlacement.profile);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _IdentityMasthead(
            dependencies: dependencies,
            handle: handle,
            initials: initials,
            accountId: session?.accountId ?? '',
            loggedIn: session?.isLoggedIn ?? false,
            role: showAdmin ? context.l10n.admin : null,
            onOpenSettings: showSettings
                ? () => onSelect(ProfileAction.settings)
                : null,
          ),
          if (showStore) ...[
            const SizedBox(height: AppSpacing.md),
            ThemeSlotHost(
              slot: FeatureSlots.profileStore,
              child: FeatureStageCard(
                title: context.l10n.store,
                eyebrow: context.l10n.decillionStore,
                // Kashi keeps the Store card compact: eyebrow, title, chips.
                subtitle: ThemeChrome.isKashi(context)
                    ? ''
                    : context.l10n.agentsAppsAndThemesInOne,
                icon: Icons.storefront_rounded,
                accent: scheme.primary,
                secondary: scheme.tertiary,
                badges: [
                  FeatureStageBadge(Icons.smart_toy_outlined, context.l10n.myBots),
                  FeatureStageBadge(Icons.travel_explore_rounded, context.l10n.market),
                  FeatureStageBadge(Icons.palette_outlined, context.l10n.themes),
                ],
                onTap: () => onSelect(ProfileAction.store),
              ),
            ),
          ],
          if (showWallet) ...[
            const SizedBox(height: AppSpacing.sm),
            ThemeSlotHost(
              slot: FeatureSlots.profileWallet,
              child: FeatureStageCard(
                filled: true,
                highlight: _WalletBalance(dependencies: dependencies),
                title: context.l10n.wallet,
                eyebrow: context.l10n.balanceUsage,
                subtitle: context.l10n.creditsPurchasesAndWhatEachProject,
                icon: Icons.account_balance_wallet_rounded,
                accent: scheme.primary,
                secondary: scheme.tertiary,
                badges: [
                  FeatureStageBadge(Icons.add_rounded, context.l10n.topUp, primary: true),
                  FeatureStageBadge(Icons.query_stats_rounded, context.l10n.usage),
                ],
                onTap: () => onSelect(ProfileAction.wallet),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          QuietList(
            children: [
              QuietTile(
                icon: Icons.devices_outlined,
                label: context.l10n.devices,
                onTap: () => onSelect(ProfileAction.devices),
              ),
              QuietTile(
                icon: Icons.api_rounded,
                label: context.l10n.developerApi,
                onTap: () => onSelect(ProfileAction.developer),
              ),
              if (showAdminEntry)
                ThemeSlotHost(
                  slot: FeatureSlots.profileAdmin,
                  child: QuietTile(
                    icon: Icons.admin_panel_settings_outlined,
                    label: context.l10n.adminConsole,
                    onTap: () => onSelect(ProfileAction.admin),
                  ),
                ),
              for (final island in islands)
                ThemeSlotHost(
                  slot: island.id,
                  child: QuietTile(
                    icon: island.iconData,
                    label: island.title,
                    onTap: () => openThemeIslandPage(context, island),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          QuietTile(
            icon: Icons.logout_rounded,
            label: context.l10n.logOut,
            danger: true,
            onTap: () => onSelect(ProfileAction.logout),
          ),
        ],
      ),
    );
  }
}

/// Soft identity card — avatar + handle, with Settings as the only chrome
/// control (profile & account live inside Settings).
class _IdentityMasthead extends StatelessWidget {
  const _IdentityMasthead({
    required this.dependencies,
    required this.handle,
    required this.initials,
    required this.accountId,
    required this.loggedIn,
    required this.onOpenSettings,
    this.role,
  });

  /// Small tag beside the handle (e.g. Admin).
  final String? role;

  final AppDependencies dependencies;
  final String handle;
  final String initials;
  final String accountId;
  final bool loggedIn;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SoftCard(
      accent: scheme.primary,
      radius: AppShape.inner,
      wash: true,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm + 2,
        AppSpacing.sm,
        AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          AvatarEditor(
            service: dependencies.service,
            avatar: dependencies.sessionController.avatar,
            initials: initials,
            // Kashi: initials on a lapis tint rather than a solid disc.
            filled: !ThemeChrome.isKashi(context),
            radius: 24,
            subject: context.l10n.profilePicture,
            enabled: loggedIn,
            identity: accountId,
            onChanged: dependencies.sessionController.setAvatar,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '@$handle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.2,
                              color: scheme.onSurface,
                            ),
                      ),
                    ),
                    if (role != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          role!,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  accountId.isEmpty ? context.l10n.signedOut : shortAccountId(accountId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThemeChrome.numeric(
                    context,
                    Theme.of(context).textTheme.bodySmall,
                  ).copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (onOpenSettings != null)
            IconButton.filledTonal(
              tooltip: context.l10n.settings,
              onPressed: onOpenSettings,
              style: ThemeChrome.isKashi(context)
                  ? IconButton.styleFrom(
                      backgroundColor: scheme.surfaceContainerHigh,
                      foregroundColor: scheme.onSurfaceVariant,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    )
                  : null,
              icon: const Icon(Icons.settings_outlined, size: 20),
            ),
        ],
      ),
    );
  }
}


/// Live credit balance for the Wallet card. Shows nothing until it loads,
/// and nothing if the wallet cannot be read.
class _WalletBalance extends StatefulWidget {
  const _WalletBalance({required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<_WalletBalance> createState() => _WalletBalanceState();
}

class _WalletBalanceState extends State<_WalletBalance> {
  late final Future<Wallet> _wallet = widget.dependencies.service
      .fetchWallet();

  static String _group(int n) {
    final s = n.abs().toString();
    final out = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
      out.write(s[i]);
    }
    return out.toString();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Wallet>(
      future: _wallet,
      builder: (context, snap) {
        final w = snap.data;
        if (w == null) return const SizedBox.shrink();
        final ink = DefaultTextStyle.of(context).style.color;
        return Semantics(
          label: context.l10n.creditsAvailable(w.available),
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _group(w.available),
                style: ThemeChrome.numeric(context).copyWith(
                  fontSize: 30,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -1,
                  color: ink,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                context.l10n.data('credits'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ink?.withValues(alpha: .8),
                ),
              ),
              if (w.locked > 0) ...[
                const Spacer(),
                Text(
                  '${_group(w.locked)} held',
                  style: ThemeChrome.numeric(context).copyWith(
                    fontSize: 12,
                    color: ink?.withValues(alpha: .8),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
