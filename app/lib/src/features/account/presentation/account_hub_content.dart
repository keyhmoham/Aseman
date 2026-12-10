import 'package:flutter/material.dart';

import '../../../core/formatting/billing_units.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shape.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/theme_chrome.dart';
import '../../../core/theme/theme_roles.dart';
import '../../../data/models/bale_pay.dart';
import '../../../shared/widgets/avatar.dart';
import '../../../shared/widgets/fleet_metric.dart';
import '../../../shared/widgets/settings_kit.dart';
import '../../../shared/widgets/sky_ui.dart';
import '../../admin/presentation/admin_widgets.dart';
import 'account_panel.dart';

typedef AccountAction =
    Future<void> Function(
      String namespace,
      String action,
      Map<String, dynamic> initialBody,
    );

class AccountHubContent extends StatefulWidget {
  const AccountHubContent({
    super.key,
    required this.area,
    required this.results,
    required this.onAction,
    required this.onNotifications,
    required this.notificationsSupported,
    this.shrinkWrap = false,
    this.balePay = BalePayInfo.off,
    this.onBalePay,
  });
  final AccountArea area;
  final Map<String, dynamic> results;
  final AccountAction onAction;
  final ValueChanged<bool> onNotifications;
  final bool notificationsSupported;

  /// Size to the content so settings can scroll this area with the page.
  final bool shrinkWrap;

  /// What this server sells through Bale. The wallet offers it only when it can sell something.
  final BalePayInfo balePay;
  final VoidCallback? onBalePay;

  @override
  State<AccountHubContent> createState() => _AccountHubContentState();
}

class _AccountHubContentState extends State<AccountHubContent> {
  @override
  Widget build(BuildContext context) {
    if (widget.shrinkWrap) {
      // Settings: phone-width groups that flow with the page.
      return Column(
        key: ValueKey(widget.area),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          switch (widget.area) {
            AccountArea.invitations => _invitations(),
            AccountArea.wallet => _walletGroups(),
            AccountArea.usage => _usageGroup(),
            AccountArea.account => _accountGroups(),
          },
        ],
      );
    }
    // A phone-width panel gets the same groups as settings, not the wide
    // tables (which clip and scroll sideways).
    if (MediaQuery.sizeOf(context).width < Breakpoints.compact &&
        widget.area != AccountArea.invitations) {
      return ListView(
        key: PageStorageKey('${widget.area.name}-compact'),
        padding: const EdgeInsets.only(top: 4, bottom: 28),
        children: [
          switch (widget.area) {
            AccountArea.wallet => _walletGroups(),
            AccountArea.usage => _usageGroup(),
            _ => _accountGroups(),
          },
        ],
      );
    }
    return _scrolling(context);
  }

  Widget _scrolling(BuildContext context) => ListView(
    key: PageStorageKey(widget.area.name),
    shrinkWrap: widget.shrinkWrap,
    physics: widget.shrinkWrap ? const NeverScrollableScrollPhysics() : null,
    padding: const EdgeInsets.only(top: 4, bottom: 28),
    children: [
      switch (widget.area) {
        AccountArea.invitations => _invitations(),
        AccountArea.wallet => _wallet(),
        AccountArea.usage => _usage(),
        AccountArea.account => _account(),
      },
    ],
  );

  // ---------------------------------------------------- settings: account

  Widget _accountGroups() {
    final me = _map(widget.results['auth.me']);
    final config = _map(widget.results['auth.config']);
    final scheme = Theme.of(context).colorScheme;
    final verified = me['email_verified'] == true;
    final providers = _list(config['providers']).join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          caption: context.l10n.identity,
          dividerIndent: AppSpacing.md,
          children: [
            SettingsInfoRow(
              label: context.l10n.username,
              value: '@${me['handle'] ?? '—'}',
            ),
            SettingsInfoRow(label: context.l10n.email, value: '${me['email'] ?? ''}'),
            SettingsInfoRow(
              label: context.l10n.emailStatus,
              trailing: SettingsPill(
                verified ? context.l10n.verified : context.l10n.notVerified,
                icon: verified
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                color: verified
                    ? AppColors.successOf(context)
                    : AppColors.warningOf(context),
              ),
            ),
            if (providers.isNotEmpty)
              SettingsInfoRow(label: context.l10n.signInMethod, value: providers),
          ],
        ),
        SettingsGroup(
          caption: context.l10n.manage,
          children: [
            if (!verified)
              QuietTile(
                icon: Icons.mark_email_unread_outlined,
                label: context.l10n.sendVerificationEmail,
                subtitle:
                    context.l10n.confirmThatEmailIsYours('${me['email'] ?? context.l10n.yourEmail}'),
                onTap: () =>
                    widget.onAction('auth', 'send_verification', const {}),
              ),
            QuietTile(
              icon: Icons.person_outline,
              label: context.l10n.editIdentity,
              subtitle: context.l10n.usernameAndEmail,
              onTap: () => widget.onAction('auth', 'profile_update', {
                '_mode': 'identity',
                'handle': me['handle'],
                'email': me['email'],
              }),
            ),
            QuietTile(
              icon: Icons.password_rounded,
              label: context.l10n.changePassword,
              onTap: () => widget.onAction('auth', 'profile_update', const {
                '_mode': 'password',
              }),
            ),
          ],
        ),
        if (widget.notificationsSupported)
          SettingsGroup(
            caption: context.l10n.pushNotifications,
            footer:
                context.l10n.keepsProjectInvitationsDirectMessagesAnd,
            children: [
              QuietTile(
                icon: Icons.notifications_active_outlined,
                label: context.l10n.enableOnThisDevice,
                onTap: () => widget.onNotifications(true),
              ),
              QuietTile(
                icon: Icons.notifications_off_outlined,
                label: context.l10n.disableOnThisDevice,
                accent: scheme.onSurfaceVariant,
                onTap: () => widget.onNotifications(false),
              ),
            ],
          ),
        SettingsGroup(
          caption: context.l10n.dangerZone,
          footer:
              context.l10n.permanentlyDeletesYourIdentityProjectsOwned,
          children: [
            QuietTile(
              icon: Icons.delete_forever_outlined,
              label: context.l10n.deleteAccount,
              danger: true,
              onTap: () => widget.onAction('auth', 'account_delete', {
                'confirmation': 'DELETE',
              }),
            ),
          ],
        ),
      ],
    );
  }

  // ----------------------------------------------------- settings: wallet

  /// The wallet's header: the balance first, what a person can do about it
  /// second, the lifetime figures last.
  Widget _balanceCard({
    required dynamic balance,
    required dynamic locked,
    required dynamic bought,
    required dynamic spent,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final bale = widget.balePay.canBuy && widget.onBalePay != null;
    final value = _num(balance);
    final credits = ledgerToCredits(value);
    final whole = credits.floor();
    // The cents of a credit, only when there are some: "3,048" is calmer than "3048.0041".
    final fraction = balance == null || credits == whole
        ? ''
        : compactDecimal(credits - whole).replaceFirst('0', '');

    Widget action(IconData icon, String label, VoidCallback? onTap, {required bool primary, Key? key}) {
      final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
      final i = Icon(icon, size: 18);
      return primary
          ? FilledButton.icon(key: key, onPressed: onTap, icon: i, label: child)
          : FilledButton.tonalIcon(key: key, onPressed: onTap, icon: i, label: child);
    }

    final addCredits = action(
      Icons.add_card_rounded,
      context.l10n.addCredits,
      () => widget.onAction('finance', 'purchase_confirm', const {}),
      primary: !bale,
      key: const Key('wallet-add-credits'),
    );
    final payWithBale = bale
        ? action(
            Icons.payments_outlined,
            context.l10n.buyWithBale,
            widget.onBalePay,
            primary: true,
            key: const Key('wallet-bale-pay'),
          )
        : null;

    Widget stat(IconData icon, String label, dynamic v) => Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              v == null ? '—' : groupDigits(ledgerToCredits(_num(v)).floor()),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );

    final divider = SizedBox(
      height: 36,
      child: VerticalDivider(
        width: 1,
        color: scheme.outlineVariant.withValues(alpha: .6),
      ),
    );

    return SoftCard(
      radius: AppShape.card,
      wash: true,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EyebrowLabel(context.l10n.availableBalance),
          const SizedBox(height: AppSpacing.xs + 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text.rich(
                    key: const Key('wallet-balance'),
                    TextSpan(
                      children: [
                        TextSpan(
                          text: balance == null ? '—' : groupDigits(whole),
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                          ),
                        ),
                        if (fraction.isNotEmpty)
                          TextSpan(
                            text: fraction,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                context.l10n.data(whole == 1 && fraction.isEmpty ? 'credit' : 'credits'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Text(
            balance == null ? '' : '≈ ${_usd(balance)}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          // Side by side where there is room; stacked, full width, on a narrow phone.
          LayoutBuilder(
            builder: (context, box) {
              if (payWithBale == null) {
                return SizedBox(width: double.infinity, child: addCredits);
              }
              if (box.maxWidth < 330) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    payWithBale,
                    const SizedBox(height: AppSpacing.sm),
                    addCredits,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: payWithBale),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: addCredits),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: .55),
              borderRadius: BorderRadius.circular(AppShape.inner),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: .5),
              ),
            ),
            child: Row(
              children: [
                stat(Icons.lock_outline_rounded, context.l10n.locked, locked),
                divider,
                stat(Icons.shopping_bag_outlined, context.l10n.bought, bought),
                divider,
                stat(Icons.local_fire_department_outlined, context.l10n.spent, spent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _walletGroups() {
    final scheme = Theme.of(context).colorScheme;
    final account = _map(widget.results['finance.account']);
    final wallet = _map(widget.results['finance.wallet_get']);
    final activity = _maps(account['transactions']);
    final purchases = _maps(
      _map(widget.results['finance.purchases_mine'])['purchases'],
    );
    final balance = wallet['balance'] ?? account['balance'];
    final expiring =
        activity
            .where((t) => '${t['expires_at'] ?? ''}'.isNotEmpty)
            .where((g) => '${g['grant_status']}' != 'expired')
            .toList()
          ..sort(
            (a, b) => '${a['expires_at']}'.compareTo('${b['expires_at']}'),
          );
    final requests = _maps(
      _map(widget.results['finance.credit_requests_mine'])['requests'],
    );
    final pending = requests.where((r) => '${r['status']}' == 'pending');
    const shown = 12;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Balance: the one number people come here for.
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: _balanceCard(
            balance: balance,
            locked: wallet['locked'] ?? account['locked'],
            bought: account['bought'],
            spent: account['spent'],
          ),
        ),
        if (expiring.isNotEmpty)
          SettingsGroup(
            caption: context.l10n.creditsThatExpire,
            footer:
                context.l10n.grantedCreditsAreUsedFirstAnd,
            children: [
              for (final g in expiring)
                QuietTile(
                  icon: Icons.hourglass_bottom_rounded,
                  label: '${g['base_description'] ?? 'Granted credits'}',
                  subtitle: context.l10n.expires2(_date(g['expires_at'])),
                  trailing: Text(
                    _signedCredits(g['amount']),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        SettingsGroup(
          children: [
            QuietTile(
              icon: Icons.volunteer_activism_outlined,
              label: context.l10n.complimentaryCredits,
              subtitle: pending.isEmpty
                  ? context.l10n.askTheNodeAdminForFree
                  : context.l10n.yourRequestIsWaitingForReview,
              trailing: pending.isEmpty ? null : SettingsPill(context.l10n.pending),
              onTap: pending.isEmpty
                  ? () => widget.onAction('finance', 'credit_request', const {})
                  : null,
            ),
          ],
        ),
        SettingsGroup(
          caption: context.l10n.activity,
          footer: activity.length > shown
              ? context.l10n.latestOfEntries(shown, activity.length)
              : null,
          children: activity.isEmpty
              ? [
                  SettingsEmpty(
                    icon: Icons.receipt_long_outlined,
                    title: context.l10n.noWalletActivityYet,
                    message: context.l10n.topUpsGrantsAndSpendingWill,
                  ),
                ]
              : [
                  for (final e in activity.take(shown))
                    QuietTile(
                      icon: _num(e['amount']) >= 0
                          ? Icons.south_west_rounded
                          : Icons.north_east_rounded,
                      accent: _num(e['amount']) >= 0
                          ? AppColors.successOf(context)
                          : null,
                      label: '${e['description'] ?? ''}'.isEmpty
                          ? context.l10n.walletEntry
                          : '${e['description']}',
                      subtitle: [
                        _date(e['created_at']),
                        if (e['grant_status'] == 'expired') 'expired',
                      ].join(' · '),
                      trailing: Text(
                        _signedCredits(e['amount']),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _num(e['amount']) >= 0
                              ? AppColors.successOf(context)
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                ],
        ),
        if (purchases.isNotEmpty)
          SettingsGroup(
            caption: context.l10n.purchases,
            children: [
              for (final p in purchases)
                QuietTile(
                  icon: Icons.receipt_long_outlined,
                  label: '${p['product_id'] ?? p['product'] ?? 'Credit pack'}',
                  subtitle:
                      '${_date(p['created_at'])} · ${p['status'] ?? 'credited'}',
                  trailing: Text(
                    _credits(p['amount'] ?? p['credits']),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        if (widget.results.containsKey('usage.projects')) _usageGroup(),
      ],
    );
  }

  Widget _usageGroup() {
    final usage = _maps(_map(widget.results['usage.projects'])['projects']);
    final totalSpend = usage.fold<double>(
      0,
      (sum, row) => sum + _num(row['spent']),
    );
    return SettingsGroup(
      caption: context.l10n.usageByProject,
      footer: usage.isEmpty
          ? null
          : context.l10n.totalAcrossProjects2(_credits(totalSpend), _usd(totalSpend), usage.length),
      children: usage.isEmpty
          ? [
              SettingsEmpty(
                icon: Icons.query_stats_outlined,
                title: context.l10n.noProjectUsageYet,
              ),
            ]
          : [
              for (final p in usage)
                QuietTile(
                  icon: Icons.folder_outlined,
                  label: '${p['space_name'] ?? p['name'] ?? 'Project'}',
                  subtitle:
                      context.l10n.agentModels(_credits(p['agent_time']), _credits(p['llm'])),
                  trailing: Text(
                    _credits(p['spent']),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onTap: () => widget.onAction('usage', 'summary', {
                    'space': p['space_id'],
                    'limit': 500,
                  }),
                ),
            ],
    );
  }

  Widget _invitations() {
    final response = _map(widget.results['spaces.invitations_list']);
    final rows = _maps(response['invitations']);
    if (rows.isEmpty)
      return AdminEmptyState(
        context.l10n.noInvitations,
        context.l10n.newProjectInvitationsWillAppearHere,
        icon: Icons.mark_email_read_outlined,
      );
    return Column(
      children: [
        for (final invite in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              showOrb: false,
              padding: const EdgeInsets.all(AppSpacing.sm + 2),
              child: Row(
                children: [
                  Builder(
                    builder: (context) {
                      const radius = 20.0;
                      final size = radius * 2;
                      final corners = context.avatarBorderRadius(size);
                      final picture = Avatars.of(invite['space_avatar']);
                      return HaloRing(
                        borderRadius: corners,
                        child: AvatarFace(
                          size: size,
                          borderRadius: corners,
                          backgroundColor: ThemeRoles.wellFill(context),
                          foregroundImage: picture,
                          onImageError: picture == null ? null : (_, __) {},
                          child: Icon(
                            Icons.folder_shared_outlined,
                            color: ThemeRoles.wellInk(context),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_map(invite['space'])['name'] ?? invite['space_name'] ?? 'Project invitation'}',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        Text(
                          context.l10n.invitedByWhoOnDate('${invite['inviter_handle'] ?? _map(invite['inviter'])['handle'] ?? context.l10n.aTeammate}', '${_date(invite['created_at'])}'),
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => widget.onAction(
                          'spaces',
                          'invitation_decline',
                          {'invitation': invite['id']},
                        ),
                        child: Text(context.l10n.decline),
                      ),
                      FilledButton(
                        onPressed: () => widget.onAction(
                          'spaces',
                          'invitation_accept',
                          {'invitation': invite['id']},
                        ),
                        child: Text(context.l10n.accept),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _wallet() {
    final account = _map(widget.results['finance.account']);
    final wallet = _map(widget.results['finance.wallet_get']);
    // The caller's own wallet activity, signed from their side (finance.ledger_list
    // is the node's whole ledger, not this person's).
    final activity = _maps(account['transactions']);
    final purchases = _maps(
      _map(widget.results['finance.purchases_mine'])['purchases'],
    );
    final balance = wallet['balance'] ?? account['balance'];
    // Credits granted with an end date: finance.account marks the ledger
    // entries that added them with when they lapse (or lapsed).
    final active =
        activity
            .where((t) => '${t['expires_at'] ?? ''}'.isNotEmpty)
            .where((g) => '${g['grant_status']}' != 'expired')
            .toList()
          ..sort(
            (a, b) => '${a['expires_at']}'.compareTo('${b['expires_at']}'),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 168,
              child: FleetMetric(
                label: context.l10n.availableBalance,
                value: _credits(balance),
                hint: _usd(balance),
                color: AppColors.primaryOf(context),
                live: true,
              ),
            ),
            SizedBox(
              width: 168,
              child: FleetMetric(
                label: context.l10n.locked,
                value: _credits(wallet['locked'] ?? account['locked']),
                hint: context.l10n.reservedForActiveWork,
              ),
            ),
            SizedBox(
              width: 168,
              child: FleetMetric(
                label: context.l10n.lifetimeBought,
                value: _credits(account['bought']),
                hint: context.l10n.creditPacks(purchases.length),
              ),
            ),
            SizedBox(
              width: 168,
              child: FleetMetric(
                label: context.l10n.lifetimeSpent,
                value: _credits(account['spent']),
                hint: context.l10n.acrossProjects,
              ),
            ),
          ],
        ),
        if (active.isNotEmpty) ...[
          const SizedBox(height: 18),
          AdminSectionCard(
            title: context.l10n.creditsThatExpire,
            icon: Icons.hourglass_bottom_rounded,
            subtitle:
                context.l10n.grantedCreditsAreUsedFirstAnd,
            child: Column(
              children: [
                for (final g in active)
                  AdminKeyValue(
                    '${g['base_description'] ?? 'Granted credits'} · ${_signedCredits(g['amount'])}',
                    'expires ${_date(g['expires_at'])}',
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        _creditRequests(),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: EyebrowLabel(context.l10n.walletActivity)),
            if (widget.balePay.canBuy && widget.onBalePay != null) ...[
              FilledButton.icon(
                key: const Key('wallet-bale-pay-wide'),
                onPressed: widget.onBalePay,
                icon: const Icon(Icons.payments_outlined, size: 17),
                label: Text(context.l10n.buyWithBale),
              ),
              const SizedBox(width: 8),
            ],
            FilledButton.icon(
              onPressed: () =>
                  widget.onAction('finance', 'purchase_confirm', const {}),
              icon: const Icon(Icons.add_card_rounded, size: 17),
              label: Text(context.l10n.addCredits),
            ),
          ],
        ),
        const SizedBox(height: 9),
        AdminDataTable(
          empty: context.l10n.noWalletActivityYet2,
          columns: [
            AdminTableColumn(context.l10n.when, width: 170),
            AdminTableColumn(context.l10n.description, width: 340),
            AdminTableColumn(context.l10n.type, width: 130),
            AdminTableColumn(context.l10n.amount, width: 130, align: TextAlign.end),
          ],
          rows: [
            for (final e in activity)
              [
                Text(_date(e['created_at'])),
                Text(
                  '${e['description'] ?? ''}'.isEmpty
                      ? context.l10n.walletEntry
                      : '${e['description']}',
                ),
                AdminStatusPill(
                  e['grant_status'] == 'expired'
                      ? 'expired'
                      : '${e['type'] ?? 'entry'}',
                ),
                Text(_signedCredits(e['amount']), textAlign: TextAlign.end),
              ],
          ],
        ),
        if (purchases.isNotEmpty) ...[
          const SizedBox(height: 18),
          SoftCard(
            showOrb: false,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EyebrowLabel(context.l10n.purchases),
                const SizedBox(height: AppSpacing.sm),
                QuietList(
                  children: [
                    for (final p in purchases)
                      QuietTile(
                        icon: Icons.receipt_long_outlined,
                        label:
                            '${p['product_id'] ?? p['product'] ?? 'Credit pack'}',
                        subtitle: _date(p['created_at']),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _credits(p['amount'] ?? p['credits']),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            AdminStatusPill('${p['status'] ?? 'credited'}'),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        // Usage is melted into the wallet so spend and balance live together.
        if (widget.results.containsKey('usage.projects')) ...[
          const SizedBox(height: 28),
          EyebrowLabel(context.l10n.usage),
          const SizedBox(height: 12),
          _usage(),
        ],
      ],
    );
  }

  Widget _usage() {
    final response = _map(widget.results['usage.projects']);
    final rows = _maps(response['projects']);
    final total = rows.fold<double>(0, (sum, row) => sum + _num(row['spent']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 168,
              child: FleetMetric(
                label: context.l10n.totalSpend,
                value: _credits(total),
                hint: _usd(total),
                color: AppColors.primaryOf(context),
              ),
            ),
            SizedBox(
              width: 168,
              child: FleetMetric(
                label: context.l10n.projects2,
                value: '${rows.length}',
                hint: context.l10n.withRecordedUsage,
              ),
            ),
            SizedBox(
              width: 168,
              child: FleetMetric(
                label: context.l10n.events,
                value: '${response['events'] ?? response['event_count'] ?? 0}',
                hint: context.l10n.billableActivity,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AdminDataTable(
          empty: context.l10n.noProjectUsageYet2,
          columns: [
            AdminTableColumn(context.l10n.project, width: 260),
            AdminTableColumn(context.l10n.agent, width: 120, align: TextAlign.end),
            AdminTableColumn(context.l10n.compute, width: 120, align: TextAlign.end),
            AdminTableColumn(context.l10n.apps, width: 120, align: TextAlign.end),
            AdminTableColumn(context.l10n.models, width: 120, align: TextAlign.end),
            AdminTableColumn(context.l10n.total, width: 130, align: TextAlign.end),
            AdminTableColumn(context.l10n.details, width: 130, align: TextAlign.end),
          ],
          rows: [
            for (final p in rows)
              [
                _primary(
                  '${p['space_name'] ?? p['name'] ?? 'Project'}',
                  '${p['space_id'] ?? ''}',
                ),
                Text(_credits(p['agent_time']), textAlign: TextAlign.end),
                Text(_credits(p['compute']), textAlign: TextAlign.end),
                Text(_credits(p['tools']), textAlign: TextAlign.end),
                Text(_credits(p['llm']), textAlign: TextAlign.end),
                Text(_credits(p['spent']), textAlign: TextAlign.end),
                TextButton(
                  onPressed: () => widget.onAction('usage', 'summary', {
                    'space': p['space_id'],
                    'limit': 500,
                  }),
                  child: Text(context.l10n.open),
                ),
              ],
          ],
        ),
      ],
    );
  }

  Widget _creditRequests() {
    final requests = _maps(
      _map(widget.results['finance.credit_requests_mine'])['requests'],
    );
    final pending = requests
        .where((r) => '${r['status']}' == 'pending')
        .toList();
    return AdminSectionCard(
      title: context.l10n.complimentaryCredits,
      subtitle: pending.isEmpty
          ? context.l10n.askTheNodeAdminForFree2
          : context.l10n.youHaveARequestWaitingFor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in pending.take(3))
            AdminKeyValue(
              '${r['reason'] ?? 'Credit request'}',
              'pending · ${_date(r['created_at'])}',
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: pending.isNotEmpty
                  ? null
                  : () =>
                        widget.onAction('finance', 'credit_request', const {}),
              icon: const Icon(Icons.volunteer_activism_outlined, size: 17),
              label: Text(
                pending.isNotEmpty ? context.l10n.requestPending : context.l10n.applyForCredits,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _account() {
    final me = _map(widget.results['auth.me']);
    final config = _map(widget.results['auth.config']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminSectionCard(
          title: context.l10n.signInIdentity,
          child: Column(
            children: [
              AdminKeyValue(context.l10n.username, '@${me['handle'] ?? '—'}'),
              AdminKeyValue(context.l10n.email, '${me['email'] ?? '—'}'),
              AdminKeyValue(
                context.l10n.emailStatus,
                me['email_verified'] == true ? appL10n.data('Verified') : appL10n.data('Not verified'),
              ),
              AdminKeyValue(
                context.l10n.authentication,
                _list(config['providers']).join(', '),
              ),
              if (me['email_verified'] != true)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () =>
                        widget.onAction('auth', 'send_verification', const {}),
                    child: Text(context.l10n.sendVerificationEmail),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AdminSectionCard(
          title: context.l10n.profileAndPassword,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => widget.onAction('auth', 'profile_update', {
                  '_mode': 'identity',
                  'handle': me['handle'],
                  'email': me['email'],
                }),
                icon: const Icon(Icons.person_outline, size: 17),
                label: Text(context.l10n.editIdentity),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onAction(
                  'auth',
                  'profile_update',
                  const {'_mode': 'password'},
                ),
                icon: const Icon(Icons.password_rounded, size: 17),
                label: Text(context.l10n.changePassword),
              ),
            ],
          ),
        ),
        if (widget.notificationsSupported) ...[
          const SizedBox(height: 18),
          AdminSectionCard(
            title: context.l10n.notifications,
            subtitle:
                context.l10n.keepProjectInvitationsDirectMessagesAnd,
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: () => widget.onNotifications(true),
                  child: Text(context.l10n.enableNotifications),
                ),
                OutlinedButton(
                  onPressed: () => widget.onNotifications(false),
                  child: Text(context.l10n.disable),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        AdminSectionCard(
          title: context.l10n.dangerZone,
          subtitle:
              context.l10n.permanentlyDeleteYourIdentityProjectsOwned,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.dangerOf(context),
              ),
              onPressed: () => widget.onAction('auth', 'account_delete', {
                'confirmation': 'DELETE',
              }),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(context.l10n.deleteAccount),
            ),
          ),
        ),
      ],
    );
  }
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? v.map((k, x) => MapEntry('$k', x)) : {};
List<dynamic> _list(dynamic v) => v is List ? v : const [];
List<Map<String, dynamic>> _maps(dynamic v) =>
    _list(v).whereType<Map<dynamic, dynamic>>().map(_map).toList();
double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
String _credits(dynamic v) =>
    v == null ? '—' : formatLedgerCredits(_num(v), exact: true);
String _signedCredits(dynamic v) =>
    '${_num(v) >= 0 ? '+' : ''}${formatLedgerCredits(_num(v), exact: true)}';
String _usd(dynamic v) => formatLedgerUsd(_num(v));
String _date(dynamic v) {
  if (v == null || '$v'.isEmpty) return '—';
  final d = DateTime.tryParse('$v');
  if (d == null) return '$v';
  final x = d.toLocal();
  return '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')} ${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
}

Widget _primary(String a, String b) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(a, style: const TextStyle(fontWeight: FontWeight.w800)),
    if (b.isNotEmpty)
      Builder(
        builder: (context) => Text(
          b,
          style: TextStyle(
            fontSize: 10,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
  ],
);
