part of 'admin_page_content.dart';

Widget _buildAgentsPage(_AppPageContentState state) {
    final bots = _listOfMaps(
      _map(state.widget.results['admin.bots_list'])['bots'],
    ).where((b) => '${b['kind'] ?? 'agent'}' == 'agent').toList();
    final listings = _listOfMaps(
      _map(state.widget.results['market.catalog'])['listings'],
    );
    final byBot = <String, Map<String, dynamic>>{
      for (final l in listings) '${l['bot_id'] ?? l['bot']}': l,
    };
    String status(Map<String, dynamic> b) =>
        '${byBot['${b['id']}']?['status'] ?? 'unlisted'}';
    final q = state.search.text.trim().toLowerCase();
    final rows = bots.where((b) {
      return (state.filter == 'all' || state.filter == status(b)) &&
          (q.isEmpty ||
              '${b['name']} ${b['handle']} ${b['owner_handle']} ${b['provider']} ${b['model']} ${b['fallback_models']}'
                  .toLowerCase()
                  .contains(q));
    }).toList();
    int count(String s) => bots.where((b) => status(b) == s).length;
    final models = <String, double>{};
    for (final b in bots) {
      final key = '${b['model'] ?? 'Platform default'}';
      models[key] = (models[key] ?? 0) + 1;
    }
    final palette = adminPalette(state.context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        state._toolbar(
          AdminText(
            state.context.l10n.agentsOnThisNode(bots.length),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          [
            OutlinedButton.icon(
              onPressed: () => state.widget.onAction(
                'bots',
                'agent_import_samples',
                const <String, dynamic>{},
              ),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: AdminText(state.context.l10n.importCatalogue),
            ),
            FilledButton.icon(
              onPressed: () =>
                  state.widget.onAction('bots', 'bot_create', {'kind': 'agent'}),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: AdminText(state.context.l10n.addAgent),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AdminGrid(
          maxColumns: 2,
          minTileWidth: 340,
          children: [
            AdminSectionCard(
              title: state.context.l10n.marketplace,
              icon: Icons.storefront_rounded,
              child: AdminDonutPanel(
                size: 132,
                center: '${bots.length}',
                caption: 'agents',
                slices: [
                  AdminChartSlice(
                    state.context.l10n.listed,
                    count('approved').toDouble(),
                    AppColors.successOf(state.context),
                  ),
                  AdminChartSlice(
                    state.context.l10n.inReview,
                    count('pending').toDouble(),
                    AppColors.warningOf(state.context),
                  ),
                  AdminChartSlice(
                    state.context.l10n.denied,
                    count('denied').toDouble(),
                    AppColors.dangerOf(state.context),
                  ),
                  AdminChartSlice(
                    state.context.l10n.unlisted,
                    count('unlisted').toDouble(),
                    palette.first,
                  ),
                ],
              ),
            ),
            AdminSectionCard(
              title: state.context.l10n.backboneModels,
              icon: Icons.memory_rounded,
              child: AdminBarList(
                maxItems: 4,
                empty: state.context.l10n.noAgentsYet,
                items: [
                  for (final (i, e) in models.entries.indexed)
                    AdminChartSlice(
                      e.key,
                      e.value,
                      palette[(i + 1) % palette.length],
                      display:
                          '${e.value.round()} ${e.value == 1 ? 'agent' : 'agents'}',
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AdminSearchField(
          controller: state.search,
          hint: state.context.l10n.searchAgentNameHandleOwnerModel,
          onChanged: (_) => state.setState(() {}),
        ),
        const SizedBox(height: 12),
        AdminFilterChips<String>(
          selected: state.filter,
          onSelected: (v) => state.setState(() => state.filter = v),
          options: [
            AdminFilterOption('all', state.context.l10n.all, count: bots.length),
            AdminFilterOption(
              'pending',
              state.context.l10n.review,
              count: count('pending'),
              icon: Icons.rate_review_outlined,
            ),
            AdminFilterOption(
              'approved',
              state.context.l10n.listed,
              count: count('approved'),
              icon: Icons.storefront_outlined,
            ),
            AdminFilterOption(
              'denied',
              state.context.l10n.denied,
              count: count('denied'),
              icon: Icons.block_rounded,
            ),
            AdminFilterOption(
              'unlisted',
              state.context.l10n.unlisted,
              count: count('unlisted'),
              icon: Icons.visibility_off_outlined,
            ),
          ],
        ),
        const SizedBox(height: 14),
        AdminDataTable(
          empty: bots.isEmpty
              ? state.context.l10n.noAgentsHaveBeenCreatedOn
              : state.context.l10n.noAgentsMatchThisSearchOr,
          columns: [
            AdminTableColumn(state.context.l10n.agent, width: 240),
            AdminTableColumn(state.context.l10n.owner, width: 140),
            AdminTableColumn(state.context.l10n.backbone, width: 200),
            AdminTableColumn(state.context.l10n.rate, width: 110, align: TextAlign.end),
            AdminTableColumn(state.context.l10n.listing, width: 120),
            AdminTableColumn(state.context.l10n.actions, width: 220, align: TextAlign.end),
          ],
          rows: [for (final b in rows) state._agentRow(b, byBot['${b['id']}'])],
        ),
      ],
    );
  }

List<Widget> _buildAgentRow(
  _AppPageContentState state,
    Map<String, dynamic> b,
    Map<String, dynamic>? listing,
  ) {
    final status = '${listing?['status'] ?? 'unlisted'}';
    final name = '${b['name'] ?? b['handle'] ?? 'Agent'}';
    return [
      state._personCell(
        name,
        '@${b['handle'] ?? _shortId(b['id'])}',
        icon: Icons.smart_toy_rounded,
        avatar: _avatarOf(b),
      ),
      AdminText('@${b['owner_handle'] ?? _shortId(b['owner_id'])}'),
      _primaryCell(
        '${b['model'] ?? 'Default'}',
        '${b['provider'] ?? 'platform'}',
      ),
      AdminText(
        _perMinute(b['per_minute'] ?? _map(b['cost'])['per_minute']),
        textAlign: TextAlign.end,
      ),
      AdminStatusPill(status == 'approved' ? 'listed' : status),
      Wrap(
        alignment: WrapAlignment.end,
        spacing: 4,
        children: [
          IconButton(
            tooltip: state.context.l10n.editAgent,
            onPressed: () => state.widget.onAction('bots', 'bot_edit', {
              'bot': b['id'],
              'name': b['name'],
              'instructions': b['instructions'],
              'provider': b['provider'],
              'model': b['model'],
              'cost':
                  b['cost'] ??
                  {if (b['per_minute'] != null) 'per_minute': b['per_minute']},
              '_kind': 'agent',
            }),
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
          if (status == 'pending') ...[
            IconButton.filledTonal(
              tooltip: state.context.l10n.approveListing,
              onPressed: () => state.widget.onDirectAction('market', 'approve', {
                'listing': listing?['id'],
                'bot': b['id'],
              }),
              icon: Icon(
                Icons.check_rounded,
                size: 18,
                color: AppColors.successOf(state.context),
              ),
            ),
            IconButton(
              tooltip: state.context.l10n.denyListing,
              onPressed: () => state.widget.onAction('market', 'deny', {
                'listing': listing?['id'],
                'bot': b['id'],
                '_name': name,
              }),
              icon: Icon(
                Icons.block_rounded,
                size: 18,
                color: AppColors.dangerOf(state.context),
              ),
            ),
          ] else
            IconButton(
              tooltip: status == 'unlisted' ? state.context.l10n.listInMarket : state.context.l10n.unlist,
              onPressed: () => status == 'unlisted'
                  ? state.widget.onAction('market', 'publish', {
                      'bot': b['id'],
                      'type': 'agent',
                      'name': b['name'],
                      'description': b['description'],
                    })
                  : state.widget.onDirectAction('market', 'unpublish', {
                      'listing': listing?['id'],
                    }),
              icon: Icon(
                status == 'unlisted'
                    ? Icons.storefront_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
              ),
            ),
          AppPopupMenuButton<String>(
            tooltip: state.context.l10n.more,
            onSelected: (_) => state.widget.onAction('bots', 'bot_delete', {
              'bot': b['id'],
              '_name': name,
            }),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: AdminText(state.context.l10n.deleteAgent),
                ),
              ),
            ],
          ),
        ],
      ),
    ];
  }

Widget _buildAppsPage(_AppPageContentState state) {
    final bots = _listOfMaps(_map(state.widget.results['admin.bots_list'])['bots'])
        .where((b) {
          final kind = '${b['kind'] ?? ''}';
          return kind == 'tool' || kind == 'mcp';
        })
        .toList();
    // Servers rooms added from the MCP directory (Glama), shared by every room
    // that has one: who is signed in to each, and whether it has a sign-in app.
    final directory = _map(state.widget.results['tools.mcp_directory_list']);
    final fromDirectory = _listOfMaps(directory['servers']);
    final listings = _listOfMaps(
      _map(state.widget.results['market.catalog'])['listings'],
    );
    bool isServer(Map<String, dynamic> b) =>
        '${b['kind']}' == 'mcp' || _map(b['descriptor']).containsKey('url');
    final q = state.search.text.trim().toLowerCase();
    final rows = bots
        .where(
          (b) =>
              q.isEmpty ||
              '${b['name']} ${b['handle']} ${b['kind']} ${b['url']} ${b['description']}'
                  .toLowerCase()
                  .contains(q),
        )
        .toList();
    final listedIds = listings
        .where((l) => '${l['status']}' == 'approved')
        .map((l) => '${l['bot_id'] ?? l['bot']}')
        .toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminGrid(
          children: [
            AdminStatCard(
              label: state.context.l10n.apps,
              value: '${bots.length}',
              icon: Icons.apps_rounded,
            ),
            AdminStatCard(
              label: state.context.l10n.fromMcpServers,
              value: '${bots.where(isServer).length}',
              icon: Icons.hub_rounded,
              tone: AppColors.cyanOf(state.context),
            ),
            AdminStatCard(
              label: directory['enabled'] == false
                  ? state.context.l10n.mcpDirectoryOff
                  : state.context.l10n.fromTheMcpDirectory,
              value: '${fromDirectory.length}',
              icon: Icons.travel_explore_rounded,
              tone: AppColors.cyanOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.inTheCatalog,
              value:
                  '${bots.where((b) => listedIds.contains('${b['id']}')).length}',
              icon: Icons.storefront_rounded,
              tone: AppColors.successOf(state.context),
              progress: bots.isEmpty
                  ? 0
                  : bots.where((b) => listedIds.contains('${b['id']}')).length /
                        bots.length,
            ),
          ],
        ),
        const SizedBox(height: 18),
        state._toolbar(
          AdminSearchField(
            controller: state.search,
            hint: state.context.l10n.searchApps,
            onChanged: (_) => state.setState(() {}),
          ),
          [
            FilledButton.icon(
              onPressed: () =>
                  state.widget.onAction('tools', 'mcp_register', const {}),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: AdminText(state.context.l10n.addAnApp),
            ),
          ],
        ),
        const SizedBox(height: 16),
        state._appSection(state.context.l10n.apps2(rows.length), rows, listings, isServer),
      ],
    );
  }

Widget _buildAppSection(
  _AppPageContentState state,
    String title,
    List<Map<String, dynamic>> rows,
    List<Map<String, dynamic>> listings,
    bool Function(Map<String, dynamic>) isServer,
  ) {
    return AdminSectionCard(
      title: title,
      icon: Icons.apps_rounded,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: rows.isEmpty
          ? AdminEmptyState(
              state.context.l10n.noApps,
              state.search.text.isEmpty
                  ? state.context.l10n.peopleAddAppsFromTheMcp
                  : state.context.l10n.noAppsMatchYourSearch,
              icon: Icons.apps_outlined,
            )
          : Column(
              children: [
                for (final b in rows)
                  Builder(
                    builder: (context) {
                      final server = isServer(b);
                      final listing = listings
                          .cast<Map<String, dynamic>?>()
                          .firstWhere(
                            (l) =>
                                '${l?['bot_id'] ?? l?['bot']}' == '${b['id']}',
                            orElse: () => null,
                          );
                      final listed =
                          listing != null &&
                          '${listing['status']}' != 'unlisted';
                      final name = '${b['name'] ?? b['handle'] ?? b['id']}';
                      return state._adaptiveTile(
                        leading: AdminAvatar(
                          name,
                          size: 40,
                          avatar: _avatarOf(b),
                          icon: server ? Icons.hub_rounded : Icons.apps_rounded,
                        ),
                        title: AdminText(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: AdminText(
                          [
                            server ? context.l10n.mcpServer : 'app',
                            '${b['url'] ?? _map(b['descriptor'])['url'] ?? ''}',
                            _perMinute(
                              b['per_minute'] ?? _map(b['cost'])['per_minute'],
                            ),
                          ].where((v) => v.isNotEmpty && v != '—').join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        actions: [
                          AdminStatusPill(
                            listed ? 'listed' : '${b['status'] ?? 'unlisted'}',
                          ),
                          IconButton(
                            tooltip: context.l10n.edit,
                            onPressed: () => server
                                ? state.widget.onAction('tools', 'mcp_update', {
                                    'bot': b['id'],
                                    'name': b['name'],
                                    'url':
                                        b['url'] ??
                                        _map(b['descriptor'])['url'],
                                    'auth':
                                        b['auth'] ??
                                        _map(b['descriptor'])['auth'],
                                  })
                                : state.widget.onAction('bots', 'bot_edit', {
                                    'bot': b['id'],
                                    'name': b['name'],
                                    'cost':
                                        b['cost'] ??
                                        {
                                          if (b['per_minute'] != null)
                                            'per_minute': b['per_minute'],
                                        },
                                    '_kind': '${b['kind'] ?? 'tool'}',
                                  }),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                          if (server)
                            IconButton(
                              tooltip: context.l10n.signInClient,
                              onPressed: () => state._mcpClient(b, name),
                              icon: const Icon(Icons.key_outlined, size: 18),
                            ),
                          IconButton(
                            tooltip: listed ? context.l10n.unlist : context.l10n.list,
                            onPressed: () => listed
                                ? state.widget.onDirectAction('market', 'unpublish', {
                                    'listing': listing['id'],
                                  })
                                : state.widget.onAction('market', 'publish', {
                                    'bot': b['id'],
                                    'type': '${b['kind'] ?? 'tool'}',
                                    'name': b['name'],
                                    'description': b['description'],
                                  }),
                            icon: Icon(
                              listed
                                  ? Icons.visibility_off_outlined
                                  : Icons.storefront_outlined,
                              size: 18,
                            ),
                          ),
                          IconButton(
                            tooltip: context.l10n.delete2,
                            onPressed: () => state.widget.onAction(
                              server ? 'tools' : 'bots',
                              server ? 'mcp_delete' : 'bot_delete',
                              {'bot': b['id'], '_name': name},
                            ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
    );
  }

Future<void> _buildMcpClient(_AppPageContentState state, Map<String, dynamic> server, String name) async {
    dynamic saved;
    try {
      saved = await state.widget.onDirectAction('tools', 'mcp_oauth_get', {
        'bot': server['id'],
      });
    } catch (_) {
      return; // The console reports the error.
    }
    if (!state.mounted) return;
    final s = _map(saved);
    final fields = {
      for (final k in const [
        'client_id',
        'client_secret',
        'authorization_endpoint',
        'token_endpoint',
        'scopes',
        'params',
      ])
        k: TextEditingController(
          text: k == 'client_secret' ? '' : '${s[k] ?? ''}',
        ),
    };
    const labels = {
      'client_id': 'Client id',
      'client_secret': 'Client secret',
      'authorization_endpoint': 'Authorization endpoint (optional)',
      'token_endpoint': 'Token endpoint (optional)',
      'scopes': 'Scopes (optional)',
      'params': 'Extra sign-in parameters (optional, name=value&…)',
    };
    final body = await showAppDialog<Map<String, dynamic>>(
      context: state.context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.key_rounded),
        title: AdminText(context.l10n.signInClientFor(name)),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminText(
                  context.l10n.forAProviderThatWillNot,
                ),
                if (state.widget.oauthRedirectUri.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AdminKeyValue(
                    context.l10n.redirectAddress,
                    state.widget.oauthRedirectUri,
                    mono: true,
                  ),
                ],
                const SizedBox(height: 8),
                for (final e in fields.entries) ...[
                  TextField(
                    controller: e.value,
                    obscureText: e.key == 'client_secret',
                    decoration: InputDecoration(
                      labelText: labels[e.key],
                      hintText:
                          e.key == 'client_secret' && s['has_secret'] == true
                          ? context.l10n.savedTypeANewOneTo
                          : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if ('${s['client_id'] ?? ''}'.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, {
                'bot': server['id'],
                'client_id': '',
              }),
              child: AdminText(context.l10n.removeClient),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AdminText(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'bot': server['id'],
              for (final e in fields.entries)
                if (e.key != 'client_secret' || e.value.text.trim().isNotEmpty)
                  e.key: e.value.text.trim(),
            }),
            child: AdminText(context.l10n.save),
          ),
        ],
      ),
    );
    for (final c in fields.values) {
      c.dispose();
    }
    if (body == null) return;
    try {
      await state.widget.onDirectAction('tools', 'mcp_oauth_set', body);
    } catch (_) {
      // The console reports the error.
    }
  }

Widget _buildTalentPage(_AppPageContentState state) {
    final response = _map(state.widget.results['users.accounts_list']);
    final all = _listOfMaps(response['accounts'])
        .where((account) => _map(account['profile'])['hireable'] == true)
        .map((account) {
          final profile = _map(account['profile']);
          return <String, dynamic>{
            ...account,
            'name': profile['displayName'] ?? _displayName(account),
            'skills': profile['skills'] ?? const <String>[],
            'rate': profile['rate'] ?? profile['hourlyRate'],
            'status': '${profile['marketStatus'] ?? 'pending'}' == 'denied'
                ? 'rejected'
                : '${profile['marketStatus'] ?? 'pending'}',
          };
        })
        .toList();
    final q = state.search.text.toLowerCase().trim();
    final rows = all.where((t) {
      final status = '${t['status'] ?? 'pending'}';
      return (state.filter == 'all' || state.filter == status) &&
          (q.isEmpty ||
              '${t['name']} ${t['handle']} ${t['username']} ${t['skills']}'
                  .toLowerCase()
                  .contains(q));
    }).toList();
    int count(String s) => all.where((t) => '${t['status']}' == s).length;
    final skills = <String, double>{};
    for (final t in all) {
      for (final skill in _stringList(t['skills'])) {
        skills[skill] = (skills[skill] ?? 0) + 1;
      }
    }
    final palette = adminPalette(state.context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminGrid(
          maxColumns: 2,
          minTileWidth: 340,
          children: [
            AdminSectionCard(
              title: state.context.l10n.reviewStatus,
              icon: Icons.badge_rounded,
              child: AdminDonutPanel(
                size: 132,
                center: '${all.length}',
                caption: 'people',
                slices: [
                  AdminChartSlice(
                    state.context.l10n.pending,
                    count('pending').toDouble(),
                    AppColors.warningOf(state.context),
                  ),
                  AdminChartSlice(
                    state.context.l10n.approved,
                    count('approved').toDouble(),
                    AppColors.successOf(state.context),
                  ),
                  AdminChartSlice(
                    state.context.l10n.denied,
                    count('rejected').toDouble(),
                    AppColors.dangerOf(state.context),
                  ),
                ],
              ),
            ),
            AdminSectionCard(
              title: state.context.l10n.mostOfferedSkills,
              icon: Icons.psychology_rounded,
              child: AdminBarList(
                maxItems: 4,
                empty: state.context.l10n.nobodyListsSkillsYet,
                items: [
                  for (final e in skills.entries)
                    AdminChartSlice(
                      e.key,
                      e.value,
                      palette[2],
                      display: '${e.value.round()}',
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AdminSearchField(
          controller: state.search,
          hint: state.context.l10n.searchNameUsernameOrSkills,
          onChanged: (_) => state.setState(() {}),
        ),
        const SizedBox(height: 12),
        AdminFilterChips<String>(
          selected: state.filter,
          onSelected: (v) => state.setState(() => state.filter = v),
          options: [
            AdminFilterOption(
              'pending',
              state.context.l10n.pending,
              count: count('pending'),
              icon: Icons.hourglass_empty_rounded,
            ),
            AdminFilterOption(
              'approved',
              state.context.l10n.approved,
              count: count('approved'),
              icon: Icons.verified_outlined,
            ),
            AdminFilterOption(
              'rejected',
              state.context.l10n.denied,
              count: count('rejected'),
              icon: Icons.block_rounded,
            ),
            AdminFilterOption('all', state.context.l10n.all, count: all.length),
          ],
        ),
        const SizedBox(height: 14),
        AdminDataTable(
          empty: all.isEmpty
              ? state.context.l10n.noHireableTalentMatchesThisStatus
              : state.context.l10n.noPeopleMatchYourSearch,
          columns: [
            AdminTableColumn(state.context.l10n.person, width: 230),
            AdminTableColumn(state.context.l10n.skills, width: 300),
            AdminTableColumn(state.context.l10n.rate, width: 110, align: TextAlign.end),
            AdminTableColumn(state.context.l10n.status, width: 110),
            AdminTableColumn(state.context.l10n.actions, width: 200, align: TextAlign.end),
          ],
          rows: [
            for (final t in rows)
              [
                state._personCell(
                  '${t['name'] ?? t['display_name'] ?? 'Person'}',
                  '@${t['handle'] ?? t['username'] ?? 'unknown'}',
                  avatar: _avatarOf(t),
                ),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final skill in _stringList(t['skills']).take(3))
                      _Tag(skill),
                    if (_stringList(t['skills']).length > 3)
                      _Tag('+${_stringList(t['skills']).length - 3}'),
                  ],
                ),
                AdminText(
                  _credits(t['rate'] ?? t['hourly_rate']),
                  textAlign: TextAlign.end,
                ),
                AdminStatusPill('${t['status'] ?? 'pending'}'),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 4,
                  children: [
                    if ('${t['status']}' != 'approved')
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            state.widget.onDirectAction('users', 'account_update', {
                              'account': t['id'],
                              'profile': {'marketStatus': 'approved'},
                            }),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: AdminText(state.context.l10n.approve),
                      ),
                    if ('${t['status']}' != 'rejected')
                      IconButton(
                        tooltip: state.context.l10n.deny,
                        onPressed: () =>
                            state.widget.onDirectAction('users', 'account_update', {
                              'account': t['id'],
                              'profile': {'marketStatus': 'rejected'},
                            }),
                        icon: Icon(
                          Icons.block_rounded,
                          size: 18,
                          color: AppColors.dangerOf(state.context),
                        ),
                      ),
                  ],
                ),
              ],
          ],
        ),
      ],
    );
  }

Widget _buildTalentRequestsPage(_AppPageContentState state) {
    final scheme = Theme.of(state.context).colorScheme;
    final all = _listOfMaps(
      _map(state.widget.results['talent.admin_requests'])['requests'],
    );
    final keys = _listOfMaps(
      _map(state.widget.results['talent.partner_keys'])['keys'],
    );
    int count(String s) => all.where((r) => '${r['status']}' == s).length;
    final status =
        const ['open', 'closed', 'hidden', 'deleted', 'all'].contains(state.filter)
        ? state.filter
        : 'all';
    final q = state.search.text.toLowerCase().trim();
    final rows =
        all.where((r) {
          final s = '${r['status']}';
          return (status == 'all' ? s != 'deleted' : s == status) &&
              (q.isEmpty ||
                  '${r['title']} ${r['category']} ${r['company']} ${r['owner_handle']} ${_stringList(r['skills']).join(' ')}'
                      .toLowerCase()
                      .contains(q));
        }).toList()..sort(
          (a, b) =>
              '${b['created_at'] ?? ''}'.compareTo('${a['created_at'] ?? ''}'),
        );
    String budget(Map<String, dynamic> r) {
      final amount = compactDecimal(_number(r['budget_amount']), decimals: 2);
      return switch ('${r['budget_type']}') {
        'hourly' => state.context.l10n.hour(amount),
        'monthly' => state.context.l10n.month(amount),
        _ => state.context.l10n.fixed(amount),
      };
    }

    Future<void> setStatus(Map<String, dynamic> r, String to) async {
      try {
        await state.widget.onDirectAction('talent', 'admin_request_status', {
          'id': r['id'],
          'status': to,
        });
      } catch (_) {
        // The console reports the error.
      }
    }

    final activeKeys = keys.where((k) => '${k['status']}' == 'active').length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminGrid(
          maxColumns: 3,
          children: [
            AdminStatCard(
              label: state.context.l10n.openRequests,
              value: '${count('open')}',
              hint: state.context.l10n.whatPartnersReadNow,
              icon: Icons.work_rounded,
              tone: AppColors.successOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.takenDown,
              value: '${count('hidden')}',
              hint: state.context.l10n.removedByAnAdmin,
              icon: Icons.visibility_off_rounded,
              tone: count('hidden') == 0 ? null : AppColors.warningOf(state.context),
            ),
            AdminStatCard(
              label: state.context.l10n.partnerKeys,
              value: '$activeKeys',
              hint: '${keys.length - activeKeys} revoked',
              icon: Icons.key_rounded,
            ),
          ],
        ),
        const SizedBox(height: 18),
        state._toolbar(
          AdminSearchField(
            controller: state.search,
            hint: state.context.l10n.searchTitleCategoryCompanyOrPoster,
            onChanged: (_) => state.setState(() {}),
          ),
          const [],
        ),
        const SizedBox(height: 12),
        AdminFilterChips<String>(
          selected: status,
          onSelected: (v) => state.setState(() => state.filter = v),
          options: [
            AdminFilterOption(
              'all',
              state.context.l10n.all,
              count: all.where((r) => '${r['status']}' != 'deleted').length,
            ),
            AdminFilterOption('open', state.context.l10n.open, count: count('open')),
            AdminFilterOption('closed', state.context.l10n.closed, count: count('closed')),
            AdminFilterOption('hidden', state.context.l10n.takenDown, count: count('hidden')),
            AdminFilterOption('deleted', state.context.l10n.deleted, count: count('deleted')),
          ],
        ),
        const SizedBox(height: 12),
        AdminSectionCard(
          title: state.context.l10n.requests,
          icon: Icons.work_rounded,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: rows.isEmpty
              ? AdminEmptyState(
                  state.context.l10n.noRequests,
                  state.context.l10n.jobsPeoplePostForTalentShow,
                  icon: Icons.work_outline_rounded,
                )
              : Column(
                  children: [
                    for (final r in rows)
                      ExpansionTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppShape.controlOf(state.context)),
                        ),
                        collapsedShape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppShape.controlOf(state.context)),
                        ),
                        leading: AdminAvatar(
                          '${r['title']}',
                          icon: Icons.work_rounded,
                          size: 40,
                        ),
                        title: AdminText(
                          '${r['title']}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: AdminText(
                          '${r['category']} · ${budget(r)} · @${r['owner_handle'] ?? '—'} · ${_date(r['created_at'])}',
                        ),
                        trailing: AdminStatusPill(
                          '${r['status']}' == 'hidden'
                              ? 'removed'
                              : '${r['status']}',
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          14,
                        ),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AdminKeyValue(state.context.l10n.company, '${r['company'] ?? '—'}'),
                          if ('${r['timeline'] ?? ''}'.isNotEmpty)
                            AdminKeyValue(
                              state.context.l10n.timeline,
                              _humanKey(
                                '${r['timeline']}'.replaceAll('lt_', 'under '),
                              ).toLowerCase(),
                            ),
                          if (_stringList(r['skills']).isNotEmpty)
                            AdminKeyValue(
                              state.context.l10n.skills,
                              _stringList(r['skills']).join(', '),
                            ),
                          const SizedBox(height: 6),
                          KeyedSubtree(
                            key: PageStorageKey<String>('request:${r['id']}'),
                            child: SelectableText(
                              '${r['description'] ?? ''}',
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          if ('${r['status']}' != 'deleted') ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: '${r['status']}' == 'hidden'
                                  ? OutlinedButton.icon(
                                      onPressed: () => setStatus(r, 'open'),
                                      icon: const Icon(
                                        Icons.undo_rounded,
                                        size: 18,
                                      ),
                                      label: AdminText(state.context.l10n.restore),
                                    )
                                  : OutlinedButton.icon(
                                      onPressed: () => setStatus(r, 'hidden'),
                                      icon: const Icon(
                                        Icons.visibility_off_outlined,
                                        size: 18,
                                      ),
                                      label: AdminText(state.context.l10n.takeDown),
                                    ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: state.context.l10n.partnerKeys,
          icon: Icons.key_rounded,
          subtitle:
              state.context.l10n.partnersReadTheOpenRequestsOn,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                child: FilledButton.icon(
                  onPressed: state._createPartnerKey,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: AdminText(state.context.l10n.newPartnerKey),
                ),
              ),
              if (keys.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: AdminText(state.context.l10n.noPartnerKeysYet, style: state._muted()),
                )
              else
                for (final k in keys)
                  state._adaptiveTile(
                    leading: AdminAvatar(
                      '${k['name']}',
                      icon: Icons.key_rounded,
                    ),
                    title: AdminText(
                      '${k['name']}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: SelectableText(
                      state.context.l10n.partnerKeyUsage('${k['prefix']}', '${k['last4']}', '${_integer(k['requests'])}', '${_date(k['last_used_at'])}'),
                    ),
                    actions: [
                      AdminStatusPill('${k['status']}'),
                      if ('${k['status']}' == 'active')
                        TextButton(
                          onPressed: () => state._revokePartnerKey(k),
                          child: AdminText(state.context.l10n.revoke),
                        ),
                    ],
                  ),
            ],
          ),
        ),
      ],
    );
  }

Future<void> _buildCreatePartnerKey(_AppPageContentState state) async {
    final controller = TextEditingController();
    final name = await showAppDialog<String>(
      context: state.context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.key_rounded),
        title: AdminText(context.l10n.newPartnerKey),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.l10n.partnerName,
            hintText: context.l10n.acmeRecruiting,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AdminText(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: AdminText(context.l10n.create),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty || !state.mounted) return;
    dynamic result;
    try {
      result = await state.widget.onDirectAction('talent', 'partner_key_create', {
        'name': name.trim(),
      });
    } catch (_) {
      return; // The console reports the error.
    }
    final secret = '${_map(result)['secret'] ?? ''}';
    if (secret.isEmpty || !state.mounted) return;
    await showAppDialog<void>(
      context: state.context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.key_rounded),
        title: AdminText(context.l10n.copyTheKeyNow),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminText(
              context.l10n.itIsShownOnlyThisOnce,
            ),
            const SizedBox(height: 12),
            SelectableText(
              secret,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Clipboard.setData(ClipboardData(text: secret)),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: AdminText(context.l10n.copy),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: AdminText(context.l10n.done),
          ),
        ],
      ),
    );
  }

Future<void> _buildRevokePartnerKey(_AppPageContentState state, Map<String, dynamic> key) async {
    final ok = await showAppDialog<bool>(
      context: state.context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.key_off_rounded),
        title: AdminText(context.l10n.revoke2("${key['name']}")),
        content: AdminText(
          context.l10n.thePartnerCanNoLongerRead,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: AdminText(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: AdminText(context.l10n.revoke),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await state.widget.onDirectAction('talent', 'partner_key_revoke', {
        'id': key['id'],
      });
    } catch (_) {
      // The console reports the error.
    }
  }
