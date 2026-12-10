part of 'developer_console.dart';

// ── platforms: the organization's product environments ──────────────────────

class _Platforms extends _Loaded {
  const _Platforms({super.key, required super.service, required super.org});
  @override
  State<_Platforms> createState() => _PlatformsState();
}

class _PlatformsState extends _LoadedState<_Platforms> {
  /// The id of the platform shown (null: the first).
  String? selected;

  @override
  Future<_Json> fetch() async {
    final platforms = _maps((await call('platforms_list'))['platforms']);
    if (platforms.isEmpty) return {'platforms': platforms};
    final p = platforms.firstWhere((p) => p['id'] == selected,
        orElse: () => platforms.first);
    selected = '${p['id']}';
    final _Json ref = {'platform': selected};
    final stats = await call('platform_stats', ref);
    final users = await call('platform_users', {...ref, 'limit': 50});
    final frontend = _map(p['frontend']);
    _Json build = const {};
    if (frontend.isNotEmpty && frontend['ui'] != 'web') {
      try {
        build = _map((await call('platform_client_status', ref))['build']);
      } catch (_) {
        // An older node: no platform apps.
      }
    }
    return {
      'platform': p,
      ...stats,
      'platforms': platforms,
      'users': users['users'],
      'clientBuild': build,
    };
  }

  /// Shows platform [id].
  Future<void> _select(String id) async {
    if (id == selected) return;
    selected = id;
    _godot = null;
    await reload();
  }

  Future<void> _rename(_Json platform) async {
    final name = await _ask(context, context.l10n.renamePlatform, context.l10n.name,
        initial: '${platform['name']}');
    if (name == null || name.trim().isEmpty) return;
    await change(() => call('platform_rename',
        {'platform': '${platform['id']}', 'name': name.trim()}));
  }

  Future<void> _delete(_Json platform) async {
    final ok = await _confirm(
        context,
        context.l10n.delete("${platform['name']}"),
        context.l10n.newSignUpsToStopAnd("${platform['slug']}"),
        action: context.l10n.delete2);
    if (!ok) return;
    selected = null;
    await change(
        () => call('platform_delete', {'platform': '${platform['id']}'}));
  }

  /// Picks an app the space agents built and publishes it as the platform's
  /// frontend.
  Future<void> _publishFrontend() async {
    final List<_Json> apps;
    try {
      apps = _maps((await call('platform_frontend_apps'))['apps']);
    } catch (e) {
      if (mounted) _snack(context, '$e');
      return;
    }
    if (!mounted) return;
    final picked = await showAppDialog<_Json>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.publishAFrontend),
        content: SizedBox(
          width: 460,
          child: apps.isEmpty
              ? Text(
                  context.l10n.noAppsToPublishYetIn)
              : ListView(shrinkWrap: true, children: [
                  for (final a in apps)
                    QuietTile(
                      icon: a['ui'] == 'web'
                          ? Icons.web_rounded
                          : Icons.widgets_rounded,
                      label: '${a['title']}',
                      subtitle: _frontendSubtitle(a),
                      trailing: a['audience'] == 'platform'
                          ? Chip(label: Text(context.l10n.builtForPlatforms))
                          : null,
                      onTap: () => Navigator.pop(context, a),
                    ),
                ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancel)),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    final ok = await _confirm(
        context,
        context.l10n.publish2("${picked['title']}"),
        context.l10n.thePlatformSPeopleWillOpen,
        action: context.l10n.publish);
    if (!ok) return;
    await change(() => call('platform_frontend_publish',
        {'platform': selected, 'proxy': '${picked['proxy_id']}'}));
  }

  /// Opens the published frontend as the platform's people see it: an
  /// Elpian app runs here natively; a web app opens in the browser (signed
  /// out, as a visitor, until signed in on the page).
  Future<void> _openFrontend(_Json frontend) async {
    final url = '${frontend['url']}';
    if (frontend['ui'] == 'web') {
      final base = widget.service.client.baseUrl.replaceFirst(RegExp(r'/+$'), '');
      final ok = await launchUrl(Uri.parse('$base$url'),
          mode: LaunchMode.externalApplication);
      if (!ok && mounted) _snack(context, context.l10n.couldNotOpen2(base, url));
      return;
    }
    final title = '${frontend['title']}';
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ElpianAppView(
          service: widget.service,
          page: url,
          entry: '${frontend['entry'] ?? ''}'.isEmpty
              ? 'elpian/app.js'
              : '${frontend['entry']}',
          title: title,
        ),
      ),
    ));
  }

  Future<void> _unpublishFrontend() async {
    final ok = await _confirm(context, context.l10n.takeTheFrontendDown,
        context.l10n.thePlatformSPeopleWillNo,
        action: context.l10n.takeDown);
    if (!ok) return;
    await change(
        () => call('platform_frontend_unpublish', {'platform': selected}));
  }

  Widget _frontendCard(BuildContext context, _Json platform) {
    final scheme = Theme.of(context).colorScheme;
    final frontend = _map(platform['frontend']);
    if (frontend.isEmpty) {
      return _Card(
        title: context.l10n.frontend,
        icon: Icons.web_asset_rounded,
        trailing: FilledButton.icon(
            onPressed: _publishFrontend,
            icon: const Icon(Icons.publish_rounded, size: 18),
            label: Text(context.l10n.publish)),
        child: Text(
            context.l10n.publishAnAppTheAgentsOf,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35)),
      );
    }
    final wiring = _map(frontend['wiring']);
    final agents = _maps(wiring['agents']);
    final tools = _maps(wiring['apps']);
    return _Card(
      title: context.l10n.frontend,
      icon: Icons.web_asset_rounded,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
            tooltip: context.l10n.open,
            onPressed: () => _openFrontend(frontend),
            icon: const Icon(Icons.open_in_new_rounded)),
        IconButton(
            tooltip: context.l10n.publishAnotherApp,
            onPressed: _publishFrontend,
            icon: const Icon(Icons.swap_horiz_rounded)),
        IconButton(
            tooltip: context.l10n.takeDown,
            onPressed: _unpublishFrontend,
            icon: const Icon(Icons.unpublished_outlined)),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        QuietTile(
          icon: frontend['ui'] == 'web'
              ? Icons.web_rounded
              : Icons.widgets_rounded,
          label: '${frontend['title']}',
          subtitle: frontend['ui'] == 'web'
              ? context.l10n.webApp
              : context.l10n.elpianAppRunsNativelyInBuddy,
          trailing: IconButton(
            tooltip: context.l10n.copyAddress,
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: '${frontend['url']}')),
            icon: const Icon(Icons.copy_rounded, size: 18),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SelectableText('${frontend['url']}',
            style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.5,
                color: scheme.onSurface)),
        const SizedBox(height: AppSpacing.sm),
        Text(context.l10n.inTheLoop, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        if (agents.isEmpty && tools.isEmpty)
          Text(context.l10n.thisAppUsesNoAgentsOr,
              style: TextStyle(color: scheme.onSurfaceVariant))
        else
          Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
            for (final a in agents)
              Chip(
                  avatar: const Icon(Icons.smart_toy_outlined, size: 16),
                  label: Text('${a['name']}')),
            for (final t in tools)
              Chip(
                  avatar: const Icon(Icons.extension_outlined, size: 16),
                  label: Text('${t['display_name'] ?? t['name']}')),
          ]),
        const SizedBox(height: AppSpacing.sm),
        Text(
            context.l10n.peopleOfThisPlatformReachOnly,
            style: TextStyle(
                fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.35)),
      ]),
    );
  }

  /// Whether the next build carries the Godot engine (null: as the last
  /// build had it, off for the first).
  bool? _godot;

  Future<void> _buildClient(bool godot) async {
    await change(() => call(
        'platform_client_build', {'platform': selected, 'godot': godot}));
    _godot = null;
  }

  /// The platform's own Android app: the lightweight Elpian client built
  /// for its published Elpian frontend, which anyone can install.
  Widget? _clientCard(BuildContext context, _Json platform) {
    final frontend = _map(platform['frontend']);
    if (frontend.isEmpty || frontend['ui'] == 'web') return null;
    final scheme = Theme.of(context).colorScheme;
    final client = _map(platform['client']);
    final build = _map(data['clientBuild']);
    final state = '${build['state'] ?? 'none'}';
    final base =
        widget.service.client.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final link = client.isEmpty ? '' : '$base${client['url']}';
    final building = state == 'building';
    final godot = _godot ?? client['godot'] == true;
    return _Card(
      title: context.l10n.androidApp,
      icon: Icons.android_rounded,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (building)
          IconButton(
              tooltip: context.l10n.refresh,
              onPressed: reload,
              icon: const Icon(Icons.refresh_rounded)),
        FilledButton.icon(
            onPressed: building ? null : () => _buildClient(godot),
            icon: const Icon(Icons.build_rounded, size: 18),
            label: Text(client.isEmpty ? context.l10n.build : context.l10n.buildAgain)),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            context.l10n.aLightweightAppOfThisPlatform,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35)),
        SwitchListTile(
          key: const ValueKey('client-godot'),
          contentPadding: EdgeInsets.zero,
          value: godot,
          onChanged: building ? null : (v) => setState(() => _godot = v),
          title: Text(context.l10n.n3dScenesGodotEngine),
          subtitle: Text(
              godot
                  ? context.l10n.theNextBuildCarriesTheGodot
                  : context.l10n.offAScene3dShowsItsPlaceholder,
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (client.isNotEmpty) ...[
          QuietTile(
            icon: Icons.download_rounded,
            label: client['godot'] == true
                ? context.l10n.versionNumberWithGodot('${client['version']}')
                : context.l10n.versionNumber('${client['version']}'),
            subtitle:
                context.l10n.mb(((client['size'] as num? ?? 0) / (1 << 20)).toStringAsFixed(1), "${client['appId']}"),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: context.l10n.copyDownloadAddress,
                onPressed: () => Clipboard.setData(ClipboardData(text: link)),
                icon: const Icon(Icons.copy_rounded, size: 18),
              ),
              IconButton(
                tooltip: context.l10n.download,
                onPressed: () => launchUrl(Uri.parse(link),
                    mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
            ]),
          ),
          SelectableText(link,
              style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  color: scheme.onSurface)),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (building)
          Row(children: [
            const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
                child: Text(context.l10n.building("${build['version'] ?? ''}", "${build['step'] ?? 'starting'}"))),
          ])
        else if (state == 'failed') ...[
          Text(context.l10n.theLastBuildFailed("${build['error'] ?? ''}"),
              style: TextStyle(color: scheme.error)),
          if ('${build['log'] ?? ''}'.isNotEmpty)
            SelectableText('${build['log']}',
                maxLines: 8,
                style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant)),
        ] else if (client.isEmpty)
          Text(context.l10n.notBuiltYet,
              style: TextStyle(color: scheme.onSurfaceVariant)),
      ]),
    );
  }

  Future<void> _create() async {
    final name = await _ask(context, context.l10n.newPlatform, context.l10n.name,
        hint: context.l10n.acme, action: context.l10n.next);
    if (name == null || name.trim().isEmpty || !mounted) return;
    final slug = await _ask(context, context.l10n.slug, context.l10n.urlSlug,
        hint: 'acme', action: context.l10n.create);
    if (slug == null || slug.trim().isEmpty) return;
    await change(() async {
      final made = await call(
          'platform_create', {'name': name.trim(), 'slug': slug.trim()});
      final id = _map(made['platform'])['id'];
      if (id != null) selected = '$id';
    });
  }

  /// The organization's platforms, one chosen, and a way to add another.
  Widget _picker(BuildContext context, List<_Json> platforms) {
    final scheme = Theme.of(context).colorScheme;
    return _Card(
      title: context.l10n.platforms,
      icon: Icons.layers_outlined,
      trailing: FilledButton.icon(
          onPressed: _create,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(context.l10n.newPlatform)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            context.l10n.eachPlatformIsAnIsolatedProduct,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35)),
        const SizedBox(height: AppSpacing.sm),
        Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
          for (final p in platforms)
            ChoiceChip(
                label: Text('${p['name']}'),
                selected: p['id'] == selected,
                onSelected: (_) => _select('${p['id']}')),
        ]),
      ]),
    );
  }

  @override
  Widget content(BuildContext context) {
    final platform = _map(data['platform']);
    final platforms = _maps(data['platforms']);
    final scheme = Theme.of(context).colorScheme;
    if (platform.isEmpty) {
      return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
        _Card(
          title: context.l10n.noPlatformYet,
          icon: Icons.layers_outlined,
          trailing: FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(context.l10n.create)),
          child: Text(
              context.l10n.createAnIsolatedProductEnvironmentFor,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35)),
        ),
      ]);
    }
    final users = _maps(data['users']);
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _picker(context, platforms),
      _Card(
        title: '${platform['name']}',
        icon: Icons.layers_rounded,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('@${platform['slug']}',
              style: TextStyle(
                  fontFamily: 'monospace',
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600)),
          IconButton(
              tooltip: context.l10n.rename,
              onPressed: () => _rename(platform),
              icon: const Icon(Icons.edit_outlined, size: 18)),
          IconButton(
              tooltip: context.l10n.delete2,
              onPressed: () => _delete(platform),
              icon: const Icon(Icons.delete_outline_rounded, size: 18)),
        ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 24, runSpacing: 16, children: [
            _Figure(context.l10n.users, _count(data['users'] is num ? data['users'] : users.length)),
            _Figure(context.l10n.spaces, _count(data['spaces'])),
            _Figure(context.l10n.agentsApps, _count(data['bots'])),
          ]),
          const SizedBox(height: AppSpacing.sm),
          Text(
              platform['mainAccess'] == true
                  ? context.l10n.bridgedToMainBuddyYourUsers
                  : context.l10n.isolatedOnlyThisPlatformSAccounts,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35)),
          const SizedBox(height: AppSpacing.xs),
          SelectableText(
              context.l10n.authRegisterLoginOauthWithPlatform("${platform['slug']}"),
              style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  color: scheme.onSurface)),
        ]),
      ),
      _frontendCard(context, platform),
      ?_clientCard(context, platform),
      _Card(
        title: context.l10n.localUsers,
        icon: Icons.people_outline_rounded,
        child: users.isEmpty
            ? _empty(context,
                context.l10n.noPlatformLocalAccountsYetThey)
            : Column(children: [
                for (final u in users)
                  QuietTile(
                    icon: Icons.person_outline_rounded,
                    label: '@${u['handle']}',
                    subtitle: '${u['email']} · ${u['status']}',
                  ),
              ]),
      ),
    ]);
  }
}

String _frontendSubtitle(_Json a) {
  final wiring = _map(a['wiring']);
  final names = [
    for (final x in _maps(wiring['agents'])) '${x['name']}',
    for (final x in _maps(wiring['apps'])) '${x['display_name'] ?? x['name']}',
  ];
  return [
    if ('${a['space_name'] ?? ''}'.isNotEmpty) '${a['space_name']}',
    a['ui'] == 'web' ? appL10n.web : 'Elpian',
    if (names.isNotEmpty) 'uses ${names.join(', ')}',
  ].join(' · ');
}

// ── platform API collection ──────────────────────────────────────────────────

class _Platform extends _Loaded {
  const _Platform({required super.service});
  @override
  State<_Platform> createState() => _PlatformState();
}

class _PlatformState extends _LoadedState<_Platform> {
  final search = TextEditingController();
  String ns = 'all';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  /// Expo has no developer.platform_catalog; list actions via admin.actions_list.
  Future<_Json> fetch() async {
    final raw = await widget.service.invokeAction('admin', 'actions_list');
    final map = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final namespaces = <Map<String, dynamic>>[];
    for (final n in (map['namespaces'] as List? ?? const [])) {
      if (n is! Map) continue;
      final name = '${n['namespace'] ?? n['name'] ?? ''}';
      final actions = <Map<String, dynamic>>[];
      for (final a in (n['actions'] as List? ?? const [])) {
        if (a is! Map) continue;
        actions.add({
          'name': '${a['name'] ?? ''}',
          'summary': '${a['summary'] ?? ''}',
          'path': '/v1/$name/${a['name'] ?? ''}',
        });
      }
      namespaces.add({'name': name, 'actions': actions});
    }
    return {'namespaces': namespaces};
  }

  @override
  Widget content(BuildContext context) {
    final namespaces = _maps(data['namespaces']);
    final names = [for (final n in namespaces) '${n['name']}']..sort();
    final q = search.text.toLowerCase().trim();
    final shown = namespaces.where((n) {
      if (ns != 'all' && n['name'] != ns) return false;
      if (q.isEmpty) return true;
      final hay = StringBuffer('${n['name']}');
      for (final a in _maps(n['actions'])) {
        hay.write(' ${a['name']} ${a['summary']} ${a['path']}');
      }
      return hay.toString().toLowerCase().contains(q);
    }).toList();
    final total = namespaces.fold<int>(
        0, (sum, n) => sum + _maps(n['actions']).length);
    final scheme = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _Card(
        title: context.l10n.platformCollection,
        icon: Icons.hub_rounded,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              context.l10n.everyNonAdminProductActionOn,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35)),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
              'POST ${kDeveloperApiBase.isEmpty ? '/v1/platform' : '$kDeveloperApiBase/platform'}/{namespace}/{action}\n'
              'Authorization: Bearer dk_live_…\n'
              'Content-Type: application/json',
              style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  color: scheme.onSurface,
                  height: 1.45)),
          const SizedBox(height: AppSpacing.sm),
          Text(
              context.l10n.actionsAcrossNamespacesNodeAdministrationAdm(_count(total), namespaces.length),
              style: TextStyle(
                  fontSize: 12.5, color: scheme.onSurfaceVariant)),
        ]),
      ),
      TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: context.l10n.searchNamespaceOrAction)),
      const SizedBox(height: AppSpacing.sm),
      Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
        for (final t in ['all', ...names])
          ChoiceChip(
              label: Text(t),
              selected: ns == t,
              onSelected: (_) => setState(() => ns = t)),
      ]),
      const SizedBox(height: AppSpacing.md),
      if (shown.isEmpty) _empty(context, context.l10n.noActionsMatch),
      for (final n in shown)
        _Card(
          title: '${n['name']}',
          icon: Icons.folder_open_outlined,
          trailing: Text('${_maps(n['actions']).length}',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant)),
          child: Column(
            children: [
              for (final a in _maps(n['actions']))
                if (q.isEmpty ||
                    '${a['name']} ${a['summary']} ${a['path']}'
                        .toLowerCase()
                        .contains(q))
                  QuietTile(
                    icon: Icons.bolt_outlined,
                    label: '${a['name']}',
                    subtitle: [
                      if ('${a['summary'] ?? ''}'.isNotEmpty) '${a['summary']}',
                      '${a['path']}',
                    ].join(' · '),
                    trailing: IconButton(
                      tooltip: context.l10n.copyPath,
                      onPressed: () => Clipboard.setData(
                          ClipboardData(text: '${a['path']}')),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                    ),
                  ),
            ],
          ),
        ),
    ]);
  }
}
