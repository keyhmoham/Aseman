part of 'developer_console.dart';

// ── overview ─────────────────────────────────────────────────────────────────

class _Overview extends _Loaded {
  const _Overview(
      {super.key,
      required super.service,
      required super.org,
      required this.personal,
      required this.role,
      required this.onOrgsChanged});
  final bool personal;
  final String role;
  final Future<void> Function() onOrgsChanged;

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends _LoadedState<_Overview> {
  @override
  Future<_Json> fetch() async {
    final results = await Future.wait([
      call('wallet_get'),
      call('settings_get'),
      call('usage_report', {'days': 30}),
    ]);
    return {'wallet': results[0], 'settings': results[1], 'usage': results[2]};
  }

  Future<void> _fund() async {
    final raw = await _ask(context, context.l10n.addFunds, context.l10n.amountInDollars,
        hint: '10', action: context.l10n.add2);
    final usd = double.tryParse('${raw ?? ''}'.trim());
    if (usd == null || usd <= 0) return;
    await change(
        () => call('wallet_fund', {'amount': usdToLedger(usd)}));
  }

  Future<void> _cap() async {
    final settings = _map(data['settings']);
    final raw = await _ask(context, context.l10n.monthlySpendingCap,
        context.l10n.dollarsAMonth0NoCap,
        initial: _num(settings['accountMonthlyCap']) > 0
            ? compactDecimal(ledgerToUsd(_num(settings['accountMonthlyCap'])))
            : '');
    if (raw == null) return;
    final usd = double.tryParse(raw.trim().isEmpty ? '0' : raw.trim());
    if (usd == null || usd < 0) return;
    await change(() => call('settings_save', {
          'settings': {...settings, 'accountMonthlyCap': usdToLedger(usd)}
        }));
  }

  Future<void> _rename() async {
    final name = await _ask(context, context.l10n.renameOrganization, context.l10n.name);
    if (name == null || name.trim().isEmpty) return;
    try {
      await call('org_rename', {'name': name.trim()});
      await widget.onOrgsChanged();
    } catch (e) {
      if (mounted) _snack(context, '$e');
    }
  }

  Future<void> _delete() async {
    if (!await _confirm(context, context.l10n.deleteThisOrganization,
        context.l10n.itsKeysStopWorkingAndIts,
        action: context.l10n.delete2)) {
      return;
    }
    try {
      await call('org_delete');
      await widget.onOrgsChanged();
    } catch (e) {
      if (mounted) _snack(context, '$e');
    }
  }

  @override
  Widget content(BuildContext context) {
    final wallet = _map(data['wallet']);
    final settings = _map(data['settings']);
    final total = _map(_map(data['usage'])['total']);
    final cap = _num(settings['accountMonthlyCap']);
    final owner = widget.role == 'owner';
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _Card(
        title: context.l10n.callingTheApi,
        icon: Icons.link_rounded,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (kDeveloperApiBase.isNotEmpty) ...[
            Row(children: [
              Expanded(
                  child: SelectableText(kDeveloperApiBase,
                      style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurface))),
              IconButton(
                  tooltip: context.l10n.copyBaseUrl,
                  onPressed: () => Clipboard.setData(
                      const ClipboardData(text: kDeveloperApiBase)),
                  icon: const Icon(Icons.copy_rounded, size: 18)),
            ]),
            const SizedBox(height: AppSpacing.xs),
          ],
          Text(
              context.l10n.modelsOpenAiCompatibleCalls(kDeveloperApiBase.isEmpty ? context.l10n.onYourNodesDeveloperHost : ''),
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.35)),
          const SizedBox(height: AppSpacing.sm),
          Text(
              context.l10n.platformPostV1PlatformNamespaceAction,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.35)),
        ]),
      ),
      _Card(
        title: context.l10n.money,
        icon: Icons.account_balance_wallet_outlined,
        trailing: Wrap(spacing: 8, children: [
          if (!widget.personal)
            FilledButton.tonalIcon(
                onPressed: _fund,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(context.l10n.addFunds)),
          OutlinedButton(onPressed: _cap, child: Text(context.l10n.monthlyCap)),
        ]),
        child: Wrap(spacing: 24, runSpacing: 16, children: [
          _Figure(context.l10n.balance, _usd(wallet['balance']),
              hint: widget.personal ? context.l10n.yourOwnWallet : context.l10n.thisOrganization),
          _Figure(context.l10n.thisMonth2, _usd(settings['spentMonth']),
              hint: cap > 0 ? context.l10n.ofACap(_usd(cap)) : context.l10n.noCap),
          _Figure(context.l10n.last30Days, _usd(total['spend']),
              hint:
                  context.l10n.requestsFailed2(_count(total['requests']), _count(total['errors']))),
        ]),
      ),
      if (_maps(wallet['entries']).isNotEmpty)
        _Card(
          title: context.l10n.recentMovements,
          child: Column(children: [
            for (final e in _maps(wallet['entries']).take(10))
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('${e['description']}'),
                subtitle: Text(_date(e['at'])),
                trailing: Text(_usd(e['amount']),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
      if (!widget.personal && owner)
        _Card(
          title: context.l10n.organization,
          child: Wrap(spacing: 8, children: [
            OutlinedButton(onPressed: _rename, child: Text(context.l10n.rename)),
            OutlinedButton(
                onPressed: _delete, child: Text(context.l10n.deleteOrganization)),
          ]),
        ),
    ]);
  }
}

// ── keys ─────────────────────────────────────────────────────────────────────

class _Keys extends _Loaded {
  const _Keys({super.key, required super.service, required super.org});
  @override
  State<_Keys> createState() => _KeysState();
}

class _KeysState extends _LoadedState<_Keys> {
  @override
  Future<_Json> fetch() async {
    final keys = await call('keys_list');
    var platforms = <_Json>[];
    try {
      platforms = _maps((await call('platforms_list'))['platforms']);
    } catch (_) {
      // An older node, or a role that cannot see platforms: keys still show.
    }
    return {...keys, 'platforms': platforms};
  }

  List<_Json> get _platforms => _maps(data['platforms']);

  String _platformName(dynamic id) {
    if ('${id ?? ''}'.isEmpty) return '';
    final p = _platforms.firstWhere((p) => p['id'] == id,
        orElse: () => {'name': context.l10n.aDeletedPlatform});
    return '${p['name']}';
  }

  /// Binds key [k] to one of the organization's platforms (or none).
  Future<void> _bind(_Json k) async {
    final picked = await showAppDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.platformOf("${k['name']}")),
        children: [
          SimpleDialogOption(
              onPressed: () => Navigator.pop(context, ''),
              child: Text(context.l10n.none)),
          for (final p in _platforms)
            SimpleDialogOption(
                onPressed: () => Navigator.pop(context, '${p['id']}'),
                child: Text('${p['name']}  @${p['slug']}')),
        ],
      ),
    );
    if (picked == null) return;
    await change(() => call('key_update', {
          'id': k['id'],
          'input': {
            'name': k['name'],
            'permissions': k['permissions'],
            'limits': k['limits'],
            'platform': picked,
          },
        }));
  }

  Future<void> _create() async {
    final input = await showAppDialog<_Json>(
        context: context, builder: (_) => _KeyDialog(platforms: _platforms));
    if (input == null) return;
    try {
      final r = await call('key_create', {'input': input});
      if (!mounted) return;
      await _showSecret(context, '${r['secret'] ?? ''}');
    } catch (e) {
      if (mounted) _snack(context, '$e');
    }
    await reload();
  }

  @override
  Widget content(BuildContext context) {
    final keys = _maps(data['keys']);
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _Card(
        title: context.l10n.apiKeys,
        trailing: FilledButton.icon(
            onPressed: _create,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(context.l10n.newKey)),
        child: keys.isEmpty
            ? _empty(context, context.l10n.noKeysYetMakeOneTo)
            : Column(children: [
                for (final k in keys)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(k['status'] == 'active'
                        ? Icons.key_rounded
                        : Icons.key_off_rounded),
                    title: Text('${k['name']}'),
                    subtitle: Text([
                      '${k['prefix']}…${k['last4']} · ${k['status']}',
                      if (_platformName(k['platform']).isNotEmpty)
                        'on ${_platformName(k['platform'])}',
                      context.l10n.thisMonthRequestsLastUsed(_usd(k['spentMonth']), _count(k['requests']), _date(k['lastUsedAt'])),
                    ].join(' · ')),
                    trailing: AppPopupMenuButton<String>(
                      tooltip: context.l10n.keyOptions,
                      onSelected: (v) async {
                        if (v == 'platform') await _bind(k);
                        if (v == 'revoke' &&
                            await _confirm(context, context.l10n.revoke2("${k['name']}"),
                                context.l10n.callsWithItStopWorkingAt,
                                action: context.l10n.revoke)) {
                          await change(() => call('key_revoke', {'id': k['id']}));
                        }
                        if (v == 'delete' &&
                            context.mounted &&
                            await _confirm(context, context.l10n.delete("${k['name']}"),
                                context.l10n.itIsRemovedWithItsHistory,
                                action: context.l10n.delete2)) {
                          await change(() => call('key_delete', {'id': k['id']}));
                        }
                      },
                      itemBuilder: (_) => [
                        if (k['status'] == 'active' && _platforms.isNotEmpty)
                          PopupMenuItem(
                              value: 'platform', child: Text(context.l10n.platform2)),
                        if (k['status'] == 'active')
                          PopupMenuItem(
                              value: 'revoke', child: Text(context.l10n.revoke)),
                        PopupMenuItem(
                            value: 'delete', child: Text(context.l10n.delete2)),
                      ],
                    ),
                  ),
              ]),
      ),
    ]);
  }
}

Future<void> _showSecret(BuildContext context, String secret) =>
    showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.key_rounded),
        title: Text(context.l10n.copyYourKeyNow),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(context.l10n.itIsShownOnlyThisOnce2),
          const SizedBox(height: 12),
          SelectableText(secret,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
        ]),
        actions: [
          TextButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: secret)),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: Text(context.l10n.copy)),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.done)),
        ],
      ),
    );

class _KeyDialog extends StatefulWidget {
  const _KeyDialog({this.platforms = const []});

  /// The organization's platforms: the key may be bound to one.
  final List<_Json> platforms;
  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  final _name = TextEditingController();
  final _cap = TextEditingController();
  final _rpm = TextEditingController();
  late String platform =
      widget.platforms.isEmpty ? '' : '${widget.platforms.first['id']}';
  final perms = <String, String>{
    'models': 'read',
    'chat': 'write',
    'computers': 'none',
    'files': 'none',
    'usage': 'read',
    'platform': 'write',
    // Asking the person's agents: off unless someone turns it on.
    'agents': 'none',
  };
  static const levels = {
    'models': ['none', 'read'],
    'chat': ['none', 'write'],
    'computers': ['none', 'read', 'write'],
    'files': ['none', 'read', 'write'],
    'usage': ['none', 'read'],
    'platform': ['none', 'read', 'write'],
    'agents': ['none', 'read', 'write'],
  };
  static const labels = {
    'models': 'Models',
    'chat': 'Model calls',
    'computers': 'Computers',
    'files': 'Files',
    'usage': 'Usage',
    'platform': 'Platform API',
    'agents': 'Agents',
  };

  @override
  void dispose() {
    _name.dispose();
    _cap.dispose();
    _rpm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.l10n.newApiKey),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                      controller: _name,
                      decoration: InputDecoration(
                          labelText: context.l10n.name,
                          hintText: context.l10n.productionServer,
                          border: const OutlineInputBorder())),
                  const SizedBox(height: 16),
                  for (final e in levels.entries) ...[
                    AppChoiceField<String>(
                      label: labels[e.key]!,
                      value: perms[e.key],
                      onChanged: (v) => setState(() => perms[e.key] = v),
                      choices: [
                        for (final l in e.value)
                          AppChoice(l, l[0].toUpperCase() + l.substring(1)),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (widget.platforms.isNotEmpty) ...[
                    AppChoiceField<String>(
                      label: context.l10n.platform,
                      value: platform,
                      onChanged: (v) => setState(() => platform = v),
                      choices: [
                        AppChoice('', context.l10n.none),
                        for (final p in widget.platforms)
                          AppChoice('${p['id']}', '${p['name']}'),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: _cap,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                                labelText: context.l10n.monthlyCap2,
                                hintText: 'none',
                                border: const OutlineInputBorder()))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: TextField(
                            controller: _rpm,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                                labelText: context.l10n.requestsAMinute,
                                hintText: 'default',
                                border: const OutlineInputBorder()))),
                  ]),
                ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, {
                    'name': _name.text.trim(),
                    'permissions': perms,
                    'limits': {
                      'monthlyCap': usdToLedger(
                          double.tryParse(_cap.text.trim()) ?? 0),
                      'rpm': int.tryParse(_rpm.text.trim()) ?? 0,
                      'models': <String>[],
                      'providers': <String>[],
                    },
                    if (platform.isNotEmpty) 'platform': platform,
                  }),
              child: Text(context.l10n.createKey)),
        ],
      );
}

// ── usage ────────────────────────────────────────────────────────────────────

class _Usage extends _Loaded {
  const _Usage({super.key, required super.service, required super.org});
  @override
  State<_Usage> createState() => _UsageState();
}

class _UsageState extends _LoadedState<_Usage> {
  int days = 30;

  @override
  Future<_Json> fetch() => call('usage_report',
      {'days': days, 'tz': DateTime.now().timeZoneOffset.inMinutes});

  Widget _rows(String title, List<_Json> rows) => _Card(
        title: title,
        child: rows.isEmpty
            ? _empty(context, context.l10n.nothingYet)
            : Column(children: [
                for (final r in rows)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${r['name']}'),
                    subtitle: Text(
                        context.l10n.requestsTokens(_count(r['requests']), _count(r['tokens']))),
                    trailing: Text(_usd(r['spend']),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
              ]),
      );

  @override
  Widget content(BuildContext context) {
    final total = _map(data['total']);
    final points = _maps(data['days']);
    final top = points.fold<double>(0, (m, p) => _num(p['spend']) > m ? _num(p['spend']) : m);
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      Wrap(spacing: 8, children: [
        for (final d in const [7, 30, 90])
          ChoiceChip(
              label: Text('$d days'),
              selected: days == d,
              onSelected: (_) {
                setState(() => days = d);
                reload();
              }),
      ]),
      const SizedBox(height: 12),
      _Card(
        title: context.l10n.lastDays(days),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 24, runSpacing: 16, children: [
            _Figure(context.l10n.spend, _usd(total['spend'])),
            _Figure(context.l10n.requests, _count(total['requests']),
                hint: '${_count(total['errors'])} failed'),
            _Figure(context.l10n.tokens,
                '${_count(total['tokensIn'])} / ${_count(total['tokensOut'])}',
                hint: context.l10n.inOut),
          ]),
          if (points.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 80,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final p in points)
                  Expanded(
                    child: Tooltip(
                      message: '${p['day']}: ${_usd(p['spend'])}',
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        height: top == 0 ? 2 : 2 + 76 * _num(p['spend']) / top,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
              ]),
            ),
          ],
        ]),
      ),
      _rows(context.l10n.byModel, _maps(data['byModel'])),
      _rows(context.l10n.byKey, _maps(data['byKey'])),
      _rows(context.l10n.byService, _maps(data['byService'])),
    ]);
  }
}

// ── logs ─────────────────────────────────────────────────────────────────────

class _Logs extends _Loaded {
  const _Logs({super.key, required super.service, required super.org});
  @override
  State<_Logs> createState() => _LogsState();
}

class _LogsState extends _LoadedState<_Logs> {
  String status = '';
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Future<_Json> fetch() => call('logs_list', {
        'limit': 100,
        'filter': {'status': status, 'query': query.text.trim()},
      });

  void _open(_Json l) {
    String pretty(dynamic v) =>
        v == null ? '—' : const JsonEncoder.withIndent('  ').convert(v);
    showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${l['method']} ${l['path']}'),
        content: SizedBox(
          width: 640,
          child: SingleChildScrollView(
            child: SelectableText(
                '${context.l10n.logStatusLine('${l['status']}', '${l['latencyMs']}', _usd(l['cost']))}\n'
                '${context.l10n.logModelLine('${l['model'] ?? '—'}', l['requestedModel'] != null && l['requestedModel'] != l['model'] ? context.l10n.logAskedFor('${l['requestedModel']}') : '')}\n'
                '${context.l10n.logKeyLine('${l['keyName']}', _date(l['at']))}\n'
                '${'${l['error'] ?? ''}'.isEmpty ? '' : '${context.l10n.logErrorLine('${l['error']}')}\n'}'
                '\n${context.l10n.logRequestTitle}\n${pretty(l['request'])}\n\n${context.l10n.logResponseTitle}\n${pretty(l['response'])}',
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.close)),
        ],
      ),
    );
  }

  @override
  Widget content(BuildContext context) {
    final logs = _maps(data['logs']);
    final scheme = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      Row(children: [
        Expanded(
          child: TextField(
            controller: query,
            onSubmitted: (_) => reload(),
            decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: context.l10n.searchPathModelOrKey),
          ),
        ),
        const SizedBox(width: 8),
        DropdownButton<String>(
          value: status,
          onChanged: (v) {
            setState(() => status = v ?? '');
            reload();
          },
          items: [
            DropdownMenuItem(value: '', child: Text(context.l10n.all)),
            DropdownMenuItem(value: 'success', child: Text(context.l10n.succeeded)),
            DropdownMenuItem(value: 'error', child: Text(context.l10n.failed)),
          ],
        ),
      ]),
      const SizedBox(height: 12),
      if (logs.isEmpty) _empty(context, context.l10n.noRequestsYet),
      for (final l in logs)
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => _open(l),
          leading: Icon(
              _num(l['status']) >= 400
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: _num(l['status']) >= 400 ? scheme.error : scheme.primary),
          title: Text('${l['method']} ${l['path']}'),
          subtitle: Text(
              context.l10n.ms(_date(l['at']), "${l['model'] ?? '—'}", "${l['keyName']}", "${l['latencyMs']}")),
          trailing: Text(_usd(l['cost'])),
        ),
    ]);
  }
}

// ── models ───────────────────────────────────────────────────────────────────

class _Models extends _Loaded {
  const _Models({required super.service});
  @override
  State<_Models> createState() => _ModelsState();
}

class _ModelsState extends _LoadedState<_Models> {
  final search = TextEditingController();
  String type = 'all';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Future<_Json> fetch() => widget.service.developer('models');

  static String price(_Json line) {
    final usd = _num(line['units']) / ledgerUnitsPerUsd;
    final text = usd >= 1
        ? usd.toStringAsFixed(2)
        : compactDecimal(usd, decimals: 8);
    return '${line['label']} \$$text / ${line['per']}';
  }

  @override
  Widget content(BuildContext context) {
    final all = _maps(data['models']);
    final types = {for (final m in all) '${m['type']}'}.toList()..sort();
    final q = search.text.toLowerCase().trim();
    final shown = all
        .where((m) =>
            (type == 'all' || m['type'] == type) &&
            (q.isEmpty ||
                '${m['id']} ${m['name']} ${m['creator']}'
                    .toLowerCase()
                    .contains(q)))
        .toList();
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: context.l10n.searchModels)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in ['all', ...types])
          ChoiceChip(
              label: Text(t),
              selected: type == t,
              onSelected: (_) => setState(() => type = t)),
      ]),
      const SizedBox(height: 10),
      if (shown.isEmpty) _empty(context, context.l10n.noModelsMatch),
      for (final m in shown)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${m['name'] ?? m['id']}'),
          subtitle: Text([
            '${m['id']}',
            '${m['type']}',
            if (_num(m['contextWindow']) > 0)
              '${_count(m['contextWindow'])} context',
            for (final e in _maps(m['endpoints']).take(1))
              for (final p in _maps(e['prices'])) price(p),
          ].join(' · ')),
          trailing: IconButton(
              tooltip: context.l10n.copyModelId,
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: '${m['id']}')),
              icon: const Icon(Icons.copy_rounded, size: 18)),
        ),
    ]);
  }
}

// ── playground ───────────────────────────────────────────────────────────────

class _Playground extends _Loaded {
  const _Playground({super.key, required super.service, required super.org});
  @override
  State<_Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends _LoadedState<_Playground> {
  final prompt = TextEditingController();
  String model = '';
  bool running = false;
  _Json? result;

  @override
  void dispose() {
    prompt.dispose();
    super.dispose();
  }

  @override
  Future<_Json> fetch() => widget.service.developer('models');

  Future<void> _run() async {
    if (model.isEmpty || prompt.text.trim().isEmpty) return;
    setState(() {
      running = true;
      result = null;
    });
    try {
      final r = await call('run', {
        'request': {
          'type': 'language',
          'model': model,
          'messages': [
            {'role': 'user', 'content': prompt.text.trim()}
          ],
        }
      });
      if (mounted) setState(() => result = r);
    } catch (e) {
      if (mounted) _snack(context, '$e');
    } finally {
      if (mounted) setState(() => running = false);
    }
  }

  @override
  Widget content(BuildContext context) {
    final chat =
        _maps(data['models']).where((m) => m['type'] == 'language').toList();
    if (model.isEmpty && chat.isNotEmpty) model = '${chat.first['id']}';
    final r = result;
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _Card(
        title: context.l10n.tryAModel,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (chat.isEmpty)
            _empty(context, context.l10n.noLanguageModelIsOfferedYet)
          else
            DropdownButtonFormField<String>(
              initialValue: model,
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: context.l10n.model, border: const OutlineInputBorder()),
              items: [
                for (final m in chat)
                  DropdownMenuItem(
                      value: '${m['id']}',
                      child: Text('${m['name'] ?? m['id']}',
                          overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => model = v ?? model),
            ),
          const SizedBox(height: 12),
          TextField(
              controller: prompt,
              minLines: 3,
              maxLines: 10,
              decoration: InputDecoration(
                  labelText: context.l10n.message2, border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          FilledButton.icon(
              onPressed: running || chat.isEmpty ? null : _run,
              icon: running
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.play_arrow_rounded),
              label: Text(context.l10n.run)),
          const SizedBox(height: 6),
          Text(context.l10n.chargedToThisOrganizationLikeAny,
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      ),
      if (r != null)
        _Card(
          title: '${r['model'] ?? model}',
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ('${r['error'] ?? ''}'.isNotEmpty)
              Text('${r['error']}',
                  style: TextStyle(color: Theme.of(context).colorScheme.error))
            else
              SelectableText('${r['text'] ?? ''}'),
            const SizedBox(height: 10),
            Text(
                context.l10n.inOutMs(_count(r['tokensIn']), _count(r['tokensOut']), _usd(r['cost']), "${r['latencyMs']}"),
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
        ),
    ]);
  }
}

// ── computers ────────────────────────────────────────────────────────────────

class _Computers extends _Loaded {
  const _Computers({super.key, required super.service, required super.org});
  @override
  State<_Computers> createState() => _ComputersState();
}

class _ComputersState extends _LoadedState<_Computers> {
  @override
  Future<_Json> fetch() async {
    final results =
        await Future.wait([call('computers_list'), call('computers_options')]);
    return {'list': results[0]['computers'], 'options': results[1]};
  }

  Future<void> _create() async {
    final input = await showAppDialog<_Json>(
        context: context,
        builder: (_) => _ComputerDialog(options: _map(data['options'])));
    if (input == null) return;
    await change(() => call('computer_create', {'input': input}));
  }

  Future<void> _exec(_Json c) async {
    final command = await _ask(context, context.l10n.runOn("${c['name']}"), context.l10n.command,
        hint: context.l10n.lsLaWorkspace, action: context.l10n.run);
    if (command == null || command.trim().isEmpty) return;
    try {
      final r = await call('computer_exec', {'id': c['id'], 'command': command});
      if (!mounted) return;
      await showAppDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.exitMs("${r['exitCode']}", "${r['ms']}")),
          content: SizedBox(
            width: 640,
            child: SingleChildScrollView(
              child: SelectableText(
                  '${r['stdout'] ?? ''}${'${r['stderr'] ?? ''}'.isEmpty ? '' : '\n--- stderr ---\n${r['stderr']}'}',
                  style:
                      const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.close)),
          ],
        ),
      );
    } catch (e) {
      if (mounted) _snack(context, '$e');
    }
  }

  @override
  Widget content(BuildContext context) {
    final list = _maps(data['list']);
    final options = _map(data['options']);
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _Card(
        title: context.l10n.computers,
        trailing: FilledButton.icon(
            onPressed: _create,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(context.l10n.newComputer)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              context.l10n.linuxMachinesYourCodeDrivesThrough("${options['idleStopMin'] ?? 30}"),
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          if (list.isEmpty) _empty(context, context.l10n.noComputersYet),
          for (final c in list)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(c['status'] == 'running'
                  ? Icons.computer_rounded
                  : Icons.desktop_access_disabled_outlined),
              title: Text('${c['name']}'),
              subtitle: Text(
                  context.l10n.vcpuGbMin("${c['status']}", compactDecimal(_num(_map(c['spec'])['cpu'])), (_num(_map(c['spec'])['memoryMb']) / 1024).toStringAsFixed(1), "${c['image']}", compactDecimal(_num(c['minutes']), decimals: 1))),
              trailing: Wrap(children: [
                if (c['status'] == 'running')
                  IconButton(
                      tooltip: context.l10n.runACommand,
                      onPressed: () => _exec(c),
                      icon: const Icon(Icons.terminal_rounded)),
                IconButton(
                    tooltip: c['status'] == 'running' ? context.l10n.stop : context.l10n.start,
                    onPressed: () => change(() => call('computer_status', {
                          'id': c['id'],
                          'status':
                              c['status'] == 'running' ? 'stopped' : 'running'
                        })),
                    icon: Icon(c['status'] == 'running'
                        ? Icons.stop_circle_outlined
                        : Icons.play_circle_outline_rounded)),
                IconButton(
                    tooltip: context.l10n.delete2,
                    onPressed: () async {
                      if (await _confirm(context, context.l10n.delete("${c['name']}"),
                          context.l10n.theComputerAndItsFilesAre,
                          action: context.l10n.delete2)) {
                        await change(
                            () => call('computer_delete', {'id': c['id']}));
                      }
                    },
                    icon: const Icon(Icons.delete_outline_rounded)),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _ComputerDialog extends StatefulWidget {
  const _ComputerDialog({required this.options});
  final _Json options;
  @override
  State<_ComputerDialog> createState() => _ComputerDialogState();
}

class _ComputerDialogState extends State<_ComputerDialog> {
  final name = TextEditingController();
  late final images = _maps(widget.options['images']);
  late String image = images.isEmpty ? '' : '${images.first['id']}';
  late double cpu =
      _num(_map(widget.options['cpu'])['default']).clamp(.25, 64).toDouble();
  late double memory = _num(_map(widget.options['memoryMb'])['default'])
      .clamp(512, 1 << 20)
      .toDouble();

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cpuRange = _map(widget.options['cpu']);
    final memRange = _map(widget.options['memoryMb']);
    final maxCpu = _num(cpuRange['max']) < .25 ? .25 : _num(cpuRange['max']);
    final maxMem = _num(memRange['max']) < 512 ? 512.0 : _num(memRange['max']);
    return AlertDialog(
      title: Text(context.l10n.newComputer),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                    controller: name,
                    decoration: InputDecoration(
                        labelText: context.l10n.name, border: const OutlineInputBorder())),
                if (images.length > 1) ...[
                  const SizedBox(height: 14),
                  AppChoiceField<String>(
                    label: context.l10n.image,
                    value: image,
                    onChanged: (v) => setState(() => image = v),
                    choices: [
                      for (final i in images)
                        AppChoice('${i['id']}', '${i['name']}',
                            hint: '${i['description'] ?? ''}'),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Text('${compactDecimal(cpu)} vCPU'),
                Slider(
                    value: cpu.clamp(.25, maxCpu),
                    min: .25,
                    max: maxCpu,
                    divisions: ((maxCpu - .25) / .25).round().clamp(1, 256),
                    onChanged: (v) => setState(() => cpu = v)),
                Text(context.l10n.gbMemory((memory / 1024).toStringAsFixed(2))),
                Slider(
                    value: memory.clamp(512, maxMem),
                    min: 512,
                    max: maxMem,
                    divisions: ((maxMem - 512) / 256).round().clamp(1, 512),
                    onChanged: (v) => setState(() => memory = v)),
              ]),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel)),
        FilledButton(
            onPressed: () => Navigator.pop(context, {
                  'name': name.text.trim(),
                  'image': image,
                  'spec': {'cpu': cpu, 'memoryMb': memory.round()},
                }),
            child: Text(context.l10n.createAndStart)),
      ],
    );
  }
}

// ── storage ──────────────────────────────────────────────────────────────────

class _Storage extends _Loaded {
  const _Storage({super.key, required super.service, required super.org});
  @override
  State<_Storage> createState() => _StorageState();
}

class _StorageState extends _LoadedState<_Storage> {
  @override
  Future<_Json> fetch() async {
    final results = await Future.wait([call('storage_info'), call('files_list')]);
    return {'info': results[0], 'files': results[1]['files']};
  }

  static String bytes(dynamic v) {
    var n = _num(v);
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var u = 0;
    while (n >= 1024 && u < units.length - 1) {
      n /= 1024;
      u++;
    }
    return '${n.toStringAsFixed(u == 0 ? 0 : 1)} ${units[u]}';
  }

  @override
  Widget content(BuildContext context) {
    final info = _map(data['info']);
    final files = _maps(data['files']);
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _Card(
        title: context.l10n.storage,
        child: Wrap(spacing: 24, runSpacing: 16, children: [
          _Figure(context.l10n.stored, bytes(info['usedBytes']),
              hint: '${_count(info['files'])} files'),
          _Figure(context.l10n.aMonth, _usd(info['perMonth']),
              hint: context.l10n.perGb(_usd(info['priceGbMonth']))),
          _Figure(context.l10n.largestFile, bytes(info['maxFileBytes'])),
        ]),
      ),
      _Card(
        title: context.l10n.files,
        child: files.isEmpty
            ? _empty(context,
                context.l10n.filesYourCodeUploadsThroughThe)
            : Column(children: [
                for (final f in files)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.insert_drive_file_outlined),
                    title: Text('${f['name']}'),
                    subtitle: Text(
                        '${bytes(f['size'])} · ${f['mime']} · ${_date(f['createdAt'])}'),
                    trailing: IconButton(
                        tooltip: context.l10n.deleteFile,
                        onPressed: () async {
                          if (await _confirm(context, context.l10n.delete("${f['name']}"),
                              context.l10n.theFileIsRemovedForGood,
                              action: context.l10n.delete2)) {
                            await change(
                                () => call('file_delete', {'id': f['id']}));
                          }
                        },
                        icon: const Icon(Icons.delete_outline_rounded)),
                  ),
              ]),
      ),
    ]);
  }
}

// ── team ─────────────────────────────────────────────────────────────────────

class _Team extends _Loaded {
  const _Team(
      {super.key,
      required super.service,
      required super.org,
      required this.personal});
  final bool personal;
  @override
  State<_Team> createState() => _TeamState();
}

class _TeamState extends _LoadedState<_Team> {
  static const roles = ['admin', 'developer', 'viewer'];

  @override
  Future<_Json> fetch() async =>
      widget.personal ? const {} : await call('members_list');

  Future<void> _invite() async {
    final handle = await _ask(context, context.l10n.inviteSomeone, context.l10n.username,
        hint: 'ada', action: context.l10n.next);
    if (handle == null || handle.trim().isEmpty || !mounted) return;
    final role = await showAppDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.joinsAs(handle.trim().replaceFirst('@', ''))),
        children: [
          for (final r in roles)
            SimpleDialogOption(
                onPressed: () => Navigator.pop(context, r), child: Text(r)),
        ],
      ),
    );
    if (role == null) return;
    await change(() => call('member_invite',
        {'handle': handle.trim().replaceFirst('@', ''), 'role': role}));
  }

  @override
  Widget content(BuildContext context) {
    if (widget.personal) {
      return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
        _Card(
          title: context.l10n.yourPersonalOrganization,
          child: _empty(context,
              context.l10n.itIsYoursAloneAndUses),
        ),
      ]);
    }
    final members = _maps(data['members']);
    final manage = data['role'] == 'owner' || data['role'] == 'admin';
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      _Card(
        title: context.l10n.people,
        trailing: manage
            ? FilledButton.icon(
                onPressed: _invite,
                icon: const Icon(Icons.person_add_alt_rounded, size: 18),
                label: Text(context.l10n.invite))
            : null,
        child: Column(children: [
          for (final m in members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline_rounded),
              title: Text('${m['name'] ?? m['handle']}${m['you'] == true ? ' (you)' : ''}'),
              subtitle: Text('@${m['handle']} · ${m['role']} · ${m['status']}'),
              trailing: manage && m['role'] != 'owner'
                  ? AppPopupMenuButton<String>(
                      tooltip: context.l10n.memberOptions,
                      onSelected: (v) => change(() => v == 'remove'
                          ? call('member_remove', {'member': m['id']})
                          : call('member_role', {'member': m['id'], 'role': v})),
                      itemBuilder: (_) => [
                        for (final r in roles)
                          if (r != m['role'])
                            PopupMenuItem(value: r, child: Text(context.l10n.make(r))),
                        PopupMenuItem(
                            value: 'remove', child: Text(context.l10n.remove)),
                      ],
                    )
                  : m['you'] == true && m['role'] != 'owner'
                      ? TextButton(
                          onPressed: () => change(
                              () => call('member_remove', {'member': m['id']})),
                          child: Text(context.l10n.leave))
                      : null,
            ),
        ]),
      ),
    ]);
  }
}

