part of 'admin_page_content.dart';

void _buildSetPeriod(_AppPageContentState state, String value) {
    state.setState(() => state.filter = value);
    final days = const {'7d': 7, '30d': 30, '90d': 90}[value];
    state.widget.onQuery?.call('finance.overview', {
      if (days != null)
        'since': DateTime.now()
            .toUtc()
            .subtract(Duration(days: days))
            .toIso8601String(),
    });
  }

Widget _buildDeveloperPage(_AppPageContentState state) {
    final overview = _map(state.widget.results['developer.admin_orgs']);
    final totals = _map(overview['totals']);
    final orgs = _listOfMaps(overview['orgs']);
    final logs = _listOfMaps(
      _map(state.widget.results['developer.admin_logs'])['logs'],
    );
    final window = _integer(totals['windowDays']);
    final q = state.search.text.toLowerCase().trim();
    final shown =
        orgs
            .where(
              (o) =>
                  q.isEmpty ||
                  '${o['name']} ${o['owner']} ${o['id']}'
                      .toLowerCase()
                      .contains(q),
            )
            .toList()
          ..sort((a, b) => _number(b['spend']).compareTo(_number(a['spend'])));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminGrid(
          maxColumns: 4,
          children: [
            AdminStatCard(
              label: state.context.l10n.organizations,
              value: '${_integer(totals['orgs'])}',
              hint:
                  state.context.l10n.activeInDays(_integer(totals['active']), window == 0 ? 30 : window),
              icon: Icons.apartment_rounded,
            ),
            AdminStatCard(
              label: state.context.l10n.spend,
              value: _money(totals['spend']),
              hint: '${_compact(totals['requests'])} requests',
              icon: Icons.payments_rounded,
              tone: AppColors.successOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.errors,
              value: _compact(totals['errors']),
              hint: state.context.l10n.failedRequests,
              icon: Icons.error_outline_rounded,
              tone: _integer(totals['errors']) == 0 ? null : AppColors.warningOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.heldInBalances,
              value: _money(totals['balances']),
              hint:
                  state.context.l10n.keysComputersRunningStored(_integer(totals['keys']), _integer(totals['running']), _bytes(totals['bytes'])),
              icon: Icons.account_balance_wallet_rounded,
            ),
          ],
        ),
        const SizedBox(height: 18),
        state._toolbar(
          AdminSearchField(
            controller: state.search,
            hint: state.context.l10n.searchOrganizationOrOwner,
            onChanged: (_) => state.setState(() {}),
          ),
          const [],
        ),
        const SizedBox(height: 12),
        AdminDataTable(
          empty: state.context.l10n.noOrganizationUsesTheDeveloperApi,
          columns: [
            AdminTableColumn(state.context.l10n.organization, width: 240),
            AdminTableColumn(state.context.l10n.balance, width: 110, align: TextAlign.end),
            AdminTableColumn(state.context.l10n.spend, width: 110, align: TextAlign.end),
            AdminTableColumn(state.context.l10n.requests, width: 110, align: TextAlign.end),
            AdminTableColumn(
              state.context.l10n.keysPeople,
              width: 130,
              align: TextAlign.end,
            ),
            AdminTableColumn(state.context.l10n.lastRequest, width: 150),
            const AdminTableColumn('', width: 90, align: TextAlign.end),
          ],
          rows: [
            for (final o in shown)
              [
                _primaryCell(
                  '${o['name']}',
                  '${o['kind'] == 'personal' ? 'personal' : 'team'} · @${o['owner'] ?? '—'}',
                ),
                AdminText(_money(o['balance']), textAlign: TextAlign.end),
                AdminText(_money(o['spend']), textAlign: TextAlign.end),
                AdminText(
                  '${_compact(o['requests'])}${_integer(o['errors']) > 0 ? ' (${_integer(o['errors'])} failed)' : ''}',
                  textAlign: TextAlign.end,
                ),
                AdminText(
                  '${_integer(o['keys'])} · ${_integer(o['members'])}',
                  textAlign: TextAlign.end,
                ),
                AdminText(_date(o['lastAt'])),
                TextButton(
                  onPressed: () => state._showDeveloperOrg(o),
                  child: AdminText(state.context.l10n.open),
                ),
              ],
          ],
        ),
        const SizedBox(height: 18),
        state._developerPlatforms(),
        const SizedBox(height: 18),
        AdminSectionCard(
          title: state.context.l10n.latestRequests,
          icon: Icons.receipt_long_rounded,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: state._developerLogs(logs, withOrg: true),
        ),
      ],
    );
  }

Widget _buildDeveloperPlatformsPage(_AppPageContentState state) {
    final platforms = _listOfMaps(
      _map(state.widget.results['developer.admin_platforms'])['platforms'],
    );
    return AdminSectionCard(
      title: state.context.l10n.platforms,
      icon: Icons.layers_rounded,
      subtitle:
          state.context.l10n.isolatedByDefaultBridgingLetsThat,
      child: platforms.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: AdminText(state.context.l10n.noPlatformsYet),
            )
          : AdminDataTable(
              empty: state.context.l10n.noPlatformsYet,
              columns: [
                AdminTableColumn(state.context.l10n.platform, width: 220),
                AdminTableColumn(state.context.l10n.slug, width: 140),
                AdminTableColumn(state.context.l10n.mainBuddy, width: 160),
                const AdminTableColumn('', width: 140, align: TextAlign.end),
              ],
              rows: [
                for (final p in platforms)
                  [
                    AdminText('${p['name']}'),
                    AdminText('${p['slug']}',
                        style: const TextStyle(fontFamily: 'monospace')),
                    AdminText(p['mainAccess'] == true ? state.context.l10n.bridged : state.context.l10n.isolated),
                    TextButton(
                      onPressed: () async {
                        await state.widget.onDirectAction(
                          'developer',
                          'admin_platform_access',
                          {
                            'platform': p['id'],
                            'access': p['mainAccess'] != true,
                          },
                        );
                        await state.widget.onRefresh();
                      },
                      child: AdminText(p['mainAccess'] == true
                          ? state.context.l10n.isolate
                          : state.context.l10n.bridgeToBuddy),
                    ),
                  ],
              ],
            ),
    );
  }

Widget _buildDeveloperLogs(
  _AppPageContentState state,
    List<Map<String, dynamic>> logs, {
    bool withOrg = false,
  }) => AdminDataTable(
    empty: state.context.l10n.noRequestsYet,
    columns: [
      AdminTableColumn(state.context.l10n.time, width: 150),
      if (withOrg) AdminTableColumn(state.context.l10n.organization, width: 160),
      AdminTableColumn(state.context.l10n.request, width: 260),
      AdminTableColumn(state.context.l10n.model, width: 200),
      AdminTableColumn(state.context.l10n.status, width: 90),
      AdminTableColumn(state.context.l10n.tokens, width: 120, align: TextAlign.end),
      AdminTableColumn(state.context.l10n.cost, width: 90, align: TextAlign.end),
    ],
    rows: [
      for (final l in logs)
        [
          AdminText(_date(l['at'])),
          if (withOrg) AdminText('${l['orgName'] ?? l['org'] ?? '—'}'),
          _primaryCell(
            '${l['method'] ?? ''} ${l['path'] ?? ''}',
            '${l['keyName'] ?? ''} · ${_integer(l['latencyMs'])} ms',
          ),
          _primaryCell(
            '${l['model'] ?? '—'}',
            '${l['provider'] ?? ''}${'${l['error'] ?? ''}'.isEmpty ? '' : ' · ${l['error']}'}',
          ),
          AdminStatusPill(
            _integer(l['status']) >= 400
                ? 'failed ${_integer(l['status'])}'
                : 'ok ${_integer(l['status'])}',
          ),
          AdminText(
            '${_compact(l['tokensIn'])} / ${_compact(l['tokensOut'])}',
            textAlign: TextAlign.end,
          ),
          AdminText(_money(l['cost']), textAlign: TextAlign.end),
        ],
    ],
  );

Future<void> _buildShowDeveloperOrg(_AppPageContentState state, Map<String, dynamic> org) async {
    dynamic value;
    try {
      value = await state.widget.onDirectAction('developer', 'admin_org', {
        'org': org['id'],
      });
    } catch (_) {
      return; // The console reports the error.
    }
    if (!state.mounted) return;
    final d = _map(value);
    final total = _map(_map(d['usage'])['total']);
    final storage = _map(d['storage']);
    final settings = _map(d['settings']);
    await showAppDialog<void>(
      context: state.context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980, maxHeight: 760),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  AdminAvatar(
                    '${org['name']}',
                    size: 44,
                    icon: Icons.apartment_rounded,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _primaryCell(
                      '${org['name']}',
                      '${org['id']} · @${org['owner']}',
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AdminGrid(
                maxColumns: 4,
                children: [
                  AdminStatCard(
                    label: context.l10n.balance,
                    value: _money(_map(d['org'])['balance']),
                    hint: context.l10n.heldForRunningWork(_money(d['held'])),
                    icon: Icons.account_balance_wallet_rounded,
                  ),
                  AdminStatCard(
                    label: context.l10n.spend,
                    value: _money(total['spend']),
                    hint:
                        context.l10n.requestsFailed(_compact(total['requests']), _compact(total['errors'])),
                    icon: Icons.payments_rounded,
                  ),
                  AdminStatCard(
                    label: context.l10n.monthlyCap,
                    value: _number(settings['accountMonthlyCap']) > 0
                        ? _money(settings['accountMonthlyCap'])
                        : context.l10n.none,
                    hint: context.l10n.thisMonth(_money(settings['spentMonth'])),
                    icon: Icons.savings_rounded,
                  ),
                  AdminStatCard(
                    label: context.l10n.storage,
                    value: _bytes(storage['usedBytes']),
                    hint:
                        context.l10n.filesAMonth(_integer(storage['files']), _money(storage['perMonth'])),
                    icon: Icons.cloud_rounded,
                  ),
                ],
              ),
              state._heading(context.l10n.keys),
              AdminDataTable(
                empty: context.l10n.noKeys,
                columns: [
                  AdminTableColumn(context.l10n.key, width: 240),
                  AdminTableColumn(context.l10n.status, width: 100),
                  AdminTableColumn(
                    context.l10n.thisMonth2,
                    width: 120,
                    align: TextAlign.end,
                  ),
                  AdminTableColumn(
                    context.l10n.requests,
                    width: 100,
                    align: TextAlign.end,
                  ),
                  AdminTableColumn(context.l10n.lastUsed, width: 150),
                ],
                rows: [
                  for (final k in _listOfMaps(d['keyList']))
                    [
                      _primaryCell(
                        '${k['name']}',
                        '${k['prefix']}…${k['last4']}',
                      ),
                      AdminStatusPill('${k['status']}'),
                      AdminText(_money(k['spentMonth']), textAlign: TextAlign.end),
                      AdminText(_compact(k['requests']), textAlign: TextAlign.end),
                      AdminText(_date(k['lastUsedAt'])),
                    ],
                ],
              ),
              state._heading(context.l10n.people),
              AdminDataTable(
                empty: context.l10n.noMembers,
                columns: [
                  AdminTableColumn(context.l10n.person, width: 240),
                  AdminTableColumn(context.l10n.role, width: 120),
                  AdminTableColumn(context.l10n.status, width: 120),
                ],
                rows: [
                  for (final m in _listOfMaps(d['members']))
                    [
                      _primaryCell(
                        '${m['name'] ?? m['handle']}',
                        '@${m['handle']}',
                      ),
                      AdminText('${m['role']}'),
                      AdminStatusPill('${m['status']}'),
                    ],
                ],
              ),
              if (_listOfMaps(d['computerList']).isNotEmpty) ...[
                state._heading(context.l10n.computers),
                AdminDataTable(
                  empty: context.l10n.noComputers,
                  columns: [
                    AdminTableColumn(context.l10n.computer, width: 240),
                    AdminTableColumn(context.l10n.status, width: 120),
                    AdminTableColumn(context.l10n.size, width: 160),
                    AdminTableColumn(
                      context.l10n.minutes,
                      width: 100,
                      align: TextAlign.end,
                    ),
                  ],
                  rows: [
                    for (final c in _listOfMaps(d['computerList']))
                      [
                        _primaryCell('${c['name']}', '${c['image']}'),
                        AdminStatusPill('${c['status']}'),
                        AdminText(
                          state.context.l10n.vcpuAndMemory(compactDecimal(_number(_map(c['spec'])['state.cpu'])), _bytes(_number(_map(c['spec'])['memoryMb']) * 1024 * 1024)),
                        ),
                        AdminText(
                          compactDecimal(_number(c['minutes']), decimals: 1),
                          textAlign: TextAlign.end,
                        ),
                      ],
                  ],
                ),
              ],
              state._heading(context.l10n.requests),
              state._developerLogs(_listOfMaps(d['logs'])),
            ],
          ),
        ),
      ),
    );
  }

Widget _buildFinancePage(_AppPageContentState state) {
    final o = _map(state.widget.results['finance.overview']);
    final income = _map(o['income']);
    final charged = _map(o['charged']);
    final paid = _map(o['paid_out']);
    final reconcile = _map(state.widget.results['finance.reconcile']);
    final costs = _map(state.widget.results['finance.costs']);
    final providers = _map(state.widget.results['finance.provider_costs']);
    final palette = adminPalette(state.context);
    final components = [
      AdminChartSlice(
        state.context.l10n.llmTokens,
        _number(charged['llm']),
        palette[0],
        display: _money(charged['llm']),
      ),
      AdminChartSlice(
        state.context.l10n.computers,
        _number(charged['compute']),
        palette[1],
        display: _money(charged['compute']),
      ),
      AdminChartSlice(
        state.context.l10n.agentTime,
        _number(charged['agent_time']),
        palette[2],
        display: _money(charged['agent_time']),
      ),
      AdminChartSlice(
        state.context.l10n.apps,
        _number(charged['tools']),
        palette[3],
        display: _money(charged['tools']),
      ),
    ];
    final destinations = [
      AdminChartSlice(
        state.context.l10n.creators,
        _number(paid['creators']),
        palette[4],
        display: _money(paid['creators']),
      ),
      AdminChartSlice(
        state.context.l10n.platform,
        _number(o['kept']),
        AppColors.successOf(state.context),
        display: _money(o['kept']),
      ),
    ];
    final bill = _number(
      providers['bill'] ?? providers['total'] ?? costs['compute'],
    );
    final billed = _number(providers['charged'] ?? charged['compute']);
    final issues = _listOfMaps(reconcile['issues']);
    final balanced = reconcile['ok'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminFilterChips<String>(
          selected:
              state.filter == 'all' || const {'7d', '30d', '90d'}.contains(state.filter)
              ? state.filter
              : 'all',
          onSelected: state._setPeriod,
          options: [
            AdminFilterOption(
              '7d',
              state.context.l10n.last7Days,
              icon: Icons.date_range_rounded,
            ),
            AdminFilterOption('30d', state.context.l10n.last30Days),
            AdminFilterOption('90d', state.context.l10n.last90Days),
            AdminFilterOption(
              'all',
              state.context.l10n.allTime,
              icon: Icons.all_inclusive_rounded,
            ),
          ],
        ),
        const SizedBox(height: 16),
        AdminGrid(
          children: [
            AdminStatCard(
              label: state.context.l10n.income,
              value: _money(income['credits_sold']),
              hint:
                  state.context.l10n.creditPacksSoldPurchases(_integer(income['purchases'])),
              icon: Icons.south_west_rounded,
              tone: AppColors.successOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.customerSpend,
              value: _money(charged['total']),
              hint: state.context.l10n.usedOnWork(_credits(charged['total'])),
              icon: Icons.query_stats_rounded,
            ),
            AdminStatCard(
              label: state.context.l10n.paidToCreators,
              value: _money(paid['creators']),
              hint: state.context.l10n.earnedByPeopleSAgentsAnd,
              icon: Icons.people_alt_rounded,
              tone: palette[4],
            ),
            AdminStatCard(
              label: state.context.l10n.netRevenue,
              value: _money(o['kept']),
              hint: state.context.l10n.keptByThePlatformBeforeProvider,
              icon: Icons.account_balance_rounded,
              progress: _number(charged['total']) <= 0
                  ? null
                  : _number(o['kept']) / _number(charged['total']),
              tone: _number(o['kept']) < 0
                  ? AppColors.dangerOf(state.context)
                  : AppColors.successOf(state.context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AdminGrid(
          maxColumns: 2,
          minTileWidth: 360,
          children: [
            AdminSectionCard(
              title: state.context.l10n.whatCustomersSpentItOn,
              icon: Icons.donut_large_rounded,
              child: AdminDonutPanel(
                center: _money(charged['total']),
                caption: 'spent',
                slices: components,
              ),
            ),
            AdminSectionCard(
              title: state.context.l10n.whereItEndedUp,
              icon: Icons.call_split_rounded,
              child: Column(
                children: [
                  AdminStackedBar(slices: destinations, height: 22),
                  const SizedBox(height: 14),
                  AdminKeyValue(state.context.l10n.platformLlm, _money(paid['platform_llm'])),
                  AdminKeyValue(
                    state.context.l10n.platformCompute,
                    _money(paid['platform_compute']),
                  ),
                  AdminKeyValue(state.context.l10n.platformBots, _money(paid['platform_bots'])),
                  const Divider(height: 22),
                  AdminKeyValue(
                    state.context.l10n.unspentCreditsUsersHold,
                    _money(o['held_by_users']),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: state.context.l10n.computersProviderBillVsWhatYou,
          icon: Icons.compare_arrows_rounded,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final margin = billed <= 0 ? 0.0 : (billed - bill) / billed;
              final bars = Column(
                children: [
                  AdminBarList(
                    items: [
                      AdminChartSlice(
                        context.l10n.customersCharged,
                        billed,
                        AppColors.successOf(context),
                        display: _money(billed),
                      ),
                      AdminChartSlice(
                        context.l10n.providerBilled,
                        bill,
                        AppColors.warningOf(context),
                        display: _money(bill),
                      ),
                    ],
                  ),
                  for (final row in _listOfMaps(providers['by_resource']))
                    AdminKeyValue(
                      '${row['label'] ?? row['resource']}',
                      _money(row['units'] ?? row['cost']),
                    ),
                ],
              );
              final gauge = AdminGauge(
                value: margin.clamp(0, 1).toDouble(),
                label: 'margin',
                display: billed <= 0 ? '—' : '${(margin * 100).round()}%',
                color: margin < 0 ? AppColors.dangerOf(context) : AppColors.successOf(context),
                size: 124,
              );
              if (constraints.maxWidth < 520) {
                return Column(
                  children: [gauge, const SizedBox(height: 12), bars],
                );
              }
              return Row(
                children: [
                  gauge,
                  const SizedBox(width: 24),
                  Expanded(child: bars),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: state.context.l10n.ledgerCheck,
          icon: balanced ? Icons.verified_rounded : Icons.report_rounded,
          trailing: IconButton.filledTonal(
            tooltip: state.context.l10n.reconcileWallets,
            onPressed: state.widget.onRefresh,
            icon: const Icon(Icons.sync_rounded, size: 19),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AdminStatusPill(balanced ? 'healthy' : 'error'),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AdminText(
                      balanced
                          ? state.context.l10n.balancedWalletsChecked(_integer(reconcile['checked']))
                          : state.context.l10n.reconciliationInWallets(issues.length, appL10n.data(issues.length == 1 ? 'issue' : 'issues'), _integer(reconcile['checked'])),
                    ),
                  ),
                ],
              ),
              for (final issue in issues)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerOf(state.context).withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(AppShape.controlOf(state.context)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.dangerOf(state.context),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AdminText(
                              '${issue['kind']}'.replaceAll('_', ' '),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SelectableText(
                              '${issue['detail'] ?? ''} · ${issue['account_id'] ?? ''}',
                              style: state._muted(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

Widget _buildPurchasesPage(_AppPageContentState state) {
    final response = _map(state.widget.results['finance.purchases_list']);
    final all = _listOfMaps(response['purchases'] ?? response['transactions']);
    final q = state.search.text.trim().toLowerCase();
    final charged = all
        .where((p) => '${p['status']}' == 'credited' && p['sandbox'] != true)
        .toList();
    final sandbox = all.where((p) => p['sandbox'] == true).toList();
    final pending = all.where((p) => '${p['status']}' == 'pending').toList();
    final reversed = all.where((p) => '${p['status']}' == 'reversed').toList();
    final rows = all.where((p) {
      final match = switch (state.filter) {
        'live' => '${p['status']}' == 'credited' && p['sandbox'] != true,
        'sandbox' => p['sandbox'] == true,
        'pending' => '${p['status']}' == 'pending',
        'reversed' => '${p['status']}' == 'reversed',
        _ => true,
      };
      return match &&
          (q.isEmpty ||
              '${p['email']} ${p['product_id']} ${p['status']} ${p['transaction_id']} ${p['id']}'
                  .toLowerCase()
                  .contains(q));
    }).toList();
    final selectedRows = all
        .where((p) => state.selected.contains(_rowId(p)))
        .toList();
    final selectedSandbox = selectedRows
        .where((p) => p['sandbox'] == true)
        .length;
    final selectedLive = selectedRows.length - selectedSandbox;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminGrid(
          children: [
            AdminStatCard(
              label: state.context.l10n.charged,
              value: _money(_sum(charged, 'amount')),
              hint: state.context.l10n.livePurchases(charged.length),
              icon: Icons.paid_rounded,
              tone: AppColors.successOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.sandbox,
              value: _money(_sum(sandbox, 'amount')),
              hint: state.context.l10n.testTransactions(sandbox.length),
              icon: Icons.science_rounded,
              tone: AppColors.cyanOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.pending,
              value: _money(_sum(pending, 'amount')),
              hint: '${pending.length} waiting',
              icon: Icons.hourglass_top_rounded,
              tone: pending.isEmpty ? null : AppColors.warningOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.reversed,
              value: _money(_sum(reversed, 'amount')),
              hint: '${reversed.length} refunds',
              icon: Icons.undo_rounded,
              tone: reversed.isEmpty ? null : AppColors.dangerOf(state.context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: state.context.l10n.purchasesByOutcome,
          icon: Icons.stacked_bar_chart_rounded,
          child: AdminStackedBar(
            height: 20,
            slices: [
              AdminChartSlice(
                state.context.l10n.live2,
                charged.length.toDouble(),
                AppColors.successOf(state.context),
              ),
              AdminChartSlice(
                state.context.l10n.sandbox,
                sandbox.length.toDouble(),
                AppColors.cyanOf(state.context),
              ),
              AdminChartSlice(
                state.context.l10n.pending,
                pending.length.toDouble(),
                AppColors.warningOf(state.context),
              ),
              AdminChartSlice(
                state.context.l10n.reversed,
                reversed.length.toDouble(),
                AppColors.dangerOf(state.context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AdminSearchField(
          controller: state.search,
          hint: state.context.l10n.searchEmailProductOrStatus,
          onChanged: (_) => state.setState(() {}),
        ),
        const SizedBox(height: 12),
        AdminFilterChips<String>(
          selected: state.filter,
          onSelected: (v) => state.setState(() => state.filter = v),
          options: [
            AdminFilterOption('all', state.context.l10n.all, count: all.length),
            AdminFilterOption('live', state.context.l10n.live2, count: charged.length),
            AdminFilterOption('sandbox', state.context.l10n.sandbox, count: sandbox.length),
            AdminFilterOption('pending', state.context.l10n.pending, count: pending.length),
            AdminFilterOption('reversed', state.context.l10n.reversed, count: reversed.length),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: state.selected.isEmpty
              ? const SizedBox(width: double.infinity)
              : Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: ThemeRoles.selectedFill(state.context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.checklist_rounded,
                        color: ThemeRoles.selectedInk(state.context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AdminText(
                          '${state.selected.length} selected',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ThemeRoles.selectedInk(state.context),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => state.setState(state.selected.clear),
                        child: AdminText(state.context.l10n.clear),
                      ),
                      if (selectedLive > 0)
                        OutlinedButton(
                          onPressed: () => state._labelPurchases(selectedRows, true),
                          child: AdminText(state.context.l10n.markSandbox(selectedLive)),
                        ),
                      if (selectedLive > 0 && selectedSandbox > 0)
                        const SizedBox(width: 8),
                      if (selectedSandbox > 0)
                        FilledButton(
                          onPressed: () => state._labelPurchases(selectedRows, false),
                          child: AdminText(state.context.l10n.markLive(selectedSandbox)),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 14),
        AdminDataTable(
          empty: all.isEmpty
              ? state.context.l10n.creditPackSalesWillAppearHere
              : state.context.l10n.noPurchasesMatch,
          selected: (index) => state.selected.contains(_rowId(rows[index])),
          onRowTap: (index) => state.setState(() {
            final id = _rowId(rows[index]);
            state.selected.contains(id) ? state.selected.remove(id) : state.selected.add(id);
          }),
          columns: [
            const AdminTableColumn('', width: 48),
            AdminTableColumn(state.context.l10n.customer, width: 240),
            AdminTableColumn(state.context.l10n.product, width: 180),
            AdminTableColumn(state.context.l10n.amount, width: 110, align: TextAlign.end),
            AdminTableColumn(state.context.l10n.status, width: 170),
            AdminTableColumn(state.context.l10n.purchased, width: 150),
            AdminTableColumn(state.context.l10n.transaction, width: 170),
          ],
          rows: [
            for (final p in rows)
              [
                Checkbox(
                  value: state.selected.contains(_rowId(p)),
                  onChanged: (_) => state.setState(() {
                    final id = _rowId(p);
                    state.selected.contains(id)
                        ? state.selected.remove(id)
                        : state.selected.add(id);
                  }),
                ),
                state._personCell(
                  '${p['email'] ?? p['account_handle'] ?? 'Unknown'}',
                  _shortId(p['account_id']),
                ),
                AdminText('${p['product_id'] ?? p['product'] ?? '—'}'),
                AdminText(
                  _money(p['amount'] ?? p['listed_amount']),
                  textAlign: TextAlign.end,
                ),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: [
                    AdminStatusPill('${p['status'] ?? 'pending'}'),
                    if (p['sandbox'] == true) const AdminStatusPill('sandbox'),
                  ],
                ),
                AdminText(_date(p['created_at'] ?? p['purchased_at'])),
                AdminText(_shortId(p['transaction_id'] ?? p['id'])),
              ],
          ],
        ),
      ],
    );
  }

Future<void> _buildLabelPurchases(
  _AppPageContentState state,
    List<Map<String, dynamic>> purchases,
    bool sandbox,
  ) async {
    await state.widget.onDirectAction('finance', 'purchases_label', {
      'transaction_ids': purchases
          .map((p) => '${p['transaction_id'] ?? p['id']}')
          .toList(),
      'sandbox': sandbox,
    });
    if (state.mounted) state.setState(state.selected.clear);
  }

Widget _buildPayoutsPage(_AppPageContentState state) {
    final response = _map(state.widget.results['finance.payouts_list']);
    final all = _listOfMaps(response['payouts'] ?? response['requests']);
    final pending = all.where((p) => '${p['status']}' == 'pending').toList();
    final paid = all.where((p) => '${p['status']}' == 'paid').toList();
    final rejected = all.where((p) => '${p['status']}' == 'rejected').toList();
    final ordered = [...all]
      ..sort((a, b) {
        // Waiting requests first, then newest.
        final wait = ('${a['status']}' == 'pending' ? 0 : 1).compareTo(
          '${b['status']}' == 'pending' ? 0 : 1,
        );
        return wait != 0
            ? wait
            : '${b['created_at'] ?? ''}'.compareTo('${a['created_at'] ?? ''}');
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminGrid(
          maxColumns: 3,
          children: [
            AdminStatCard(
              label: state.context.l10n.waitingToPay,
              value: _money(_sum(pending, 'amount')),
              hint:
                  '${pending.length} ${pending.length == 1 ? 'request' : 'requests'}',
              icon: Icons.hourglass_top_rounded,
              tone: pending.isEmpty ? null : AppColors.warningOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.markedPaid,
              value: _money(_sum(paid, 'amount')),
              hint: state.context.l10n.thisQueueOnlyAlreadyResolved,
              icon: Icons.price_check_rounded,
              tone: AppColors.successOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.returned,
              value: _money(_sum(rejected, 'amount')),
              hint: '${rejected.length} rejected',
              icon: Icons.undo_rounded,
              tone: rejected.isEmpty ? null : AppColors.dangerOf(state.context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: state.context.l10n.queue,
          icon: Icons.payments_rounded,
          subtitle:
              state.context.l10n.payCreatorsExternallyThenRecordThe,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: ordered.isEmpty
              ? AdminEmptyState(
                  state.context.l10n.noPayouts,
                  state.context.l10n.creatorWithdrawalRequestsWillAppearHere,
                  icon: Icons.payments_outlined,
                )
              : Column(
                  children: [
                    for (final p in ordered)
                      ExpansionTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppShape.controlOf(state.context)),
                        ),
                        collapsedShape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppShape.controlOf(state.context)),
                        ),
                        initiallyExpanded:
                            '${p['status']}' == 'pending' &&
                            identical(p, ordered.first),
                        leading: AdminAvatar(
                          '${p['handle'] ?? p['account_id'] ?? '?'}',
                          size: 40,
                        ),
                        title: AdminText(
                          '${(p['handle'] ?? '').toString().isEmpty ? p['account_id'] ?? 'Creator' : '@${p['handle']}'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: AdminText(
                          '${_money(p['amount'])} · ${_date(p['created_at'])} · ${p['method'] ?? 'external'}',
                        ),
                        trailing: AdminStatusPill(
                          '${p['status'] ?? 'pending'}',
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          14,
                        ),
                        children: [
                          for (final e in _map(p['destination']).entries)
                            AdminKeyValue(
                              _humanKey(e.key),
                              '${e.value}',
                              mono: true,
                            ),
                          if (p['destination'] is String)
                            AdminKeyValue(
                              state.context.l10n.destination,
                              '${p['destination']}',
                              mono: true,
                            ),
                          AdminKeyValue(
                            state.context.l10n.requestId,
                            '${p['id'] ?? p['request_id']}',
                            mono: true,
                          ),
                          if ('${p['status']}' == 'pending') ...[
                            const SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      state._resolvePayout(p, 'rejected'),
                                  icon: const Icon(
                                    Icons.undo_rounded,
                                    size: 18,
                                  ),
                                  label: AdminText(state.context.l10n.rejectAndReturnFunds),
                                ),
                                FilledButton.icon(
                                  onPressed: () => state._resolvePayout(p, 'paid'),
                                  icon: const Icon(
                                    Icons.price_check_rounded,
                                    size: 18,
                                  ),
                                  label: AdminText(state.context.l10n.markPaid),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

void _buildResolvePayout(_AppPageContentState state, Map<String, dynamic> p, String status) =>
      state.widget.onAction('finance', 'payout_resolve', {
        'payout_id': p['id'],
        'status': status,
        '_amount': p['amount'],
        '_name': p['handle'],
      });
