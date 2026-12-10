part of 'admin_page_content.dart';

Widget _buildModelsPage(_AppPageContentState state) {
    final response = _map(state.widget.results['llm.llm_providers_list']).isNotEmpty
        ? _map(state.widget.results['llm.llm_providers_list'])
        : _map(state.widget.results['llm.llm_models']);
    final providers = _listOfMaps(response['providers']);
    final models = <Map<String, dynamic>>[];
    for (final provider in providers) {
      for (final raw in _listOfMaps(provider['models'])) {
        models.add({...raw, '_provider': provider});
      }
    }
    final q = state.search.text.trim().toLowerCase();
    final shown = models.where((m) {
      final provider = _map(m['_provider']);
      final matches = switch (state.filter) {
        'all' => true,
        'unpriced' => m['unpriced'] == true,
        'disabled' => m['disabled'] == true,
        _ =>
          '${provider['id']}' == state.filter ||
              _modelPurpose(m).toLowerCase() == state.filter,
      };
      return matches &&
          (q.isEmpty ||
              '${provider['name']} ${m['id']} ${m['name']}'
                  .toLowerCase()
                  .contains(q));
    }).toList();
    final palette = adminPalette(state.context);
    final purposeColor = {
      for (var i = 0; i < _modelKinds.length; i++)
        _modelKinds[i].$2: palette[i % palette.length],
    };
    final present = [
      for (final k in _modelKinds)
        if (models.any((m) => _modelPurpose(m) == k.$2)) k.$2,
    ];
    final unpriced = models.where((m) => m['unpriced'] == true).length;
    final disabled = models.where((m) => m['disabled'] == true).length;
    final vercel = providers.where((p) => '${p['kind']}' == 'vercel').toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminGrid(
          maxColumns: 2,
          minTileWidth: 340,
          children: [
            AdminSectionCard(
              title: state.context.l10n.modelsByPurpose,
              icon: Icons.category_rounded,
              child: AdminDonutPanel(
                size: 132,
                center: '${models.length}',
                caption: 'models',
                slices: [
                  for (final purpose in present)
                    AdminChartSlice(
                      purpose,
                      models
                          .where((m) => _modelPurpose(m) == purpose)
                          .length
                          .toDouble(),
                      purposeColor[purpose]!,
                    ),
                ],
              ),
            ),
            AdminSectionCard(
              title: state.context.l10n.outputPricePer1mTokens,
              icon: Icons.bar_chart_rounded,
              child: AdminBarList(
                maxItems: 5,
                empty: state.context.l10n.noPricedModelsYet,
                items: [
                  for (final m in models)
                    AdminChartSlice(
                      '${m['name'] ?? m['id']}',
                      _number(m['output_price']),
                      purposeColor[_modelPurpose(m)]!,
                      display: _modelPrice(m['output_price']),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        state._toolbar(
          AdminSearchField(
            controller: state.search,
            hint: state.context.l10n.searchProviderOrModel,
            onChanged: (_) => state.setState(() {}),
          ),
          [
            if (vercel.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => state._importVercel(vercel),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: AdminText(state.context.l10n.importFromVercel),
              ),
            FilledButton.icon(
              onPressed: providers.isEmpty ? null : () => state._showModel(providers),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: AdminText(state.context.l10n.addModel),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AdminFilterChips<String>(
          selected: state.filter,
          onSelected: (v) => state.setState(() => state.filter = v),
          options: [
            AdminFilterOption('all', state.context.l10n.all, count: models.length),
            for (final purpose in present)
              AdminFilterOption(
                purpose.toLowerCase(),
                purpose,
                count: models.where((m) => _modelPurpose(m) == purpose).length,
              ),
            if (unpriced > 0)
              AdminFilterOption('unpriced', state.context.l10n.needsAPrice, count: unpriced),
            if (disabled > 0)
              AdminFilterOption('disabled', state.context.l10n.disabled, count: disabled),
            for (final p in providers)
              AdminFilterOption(
                '${p['id']}',
                '${p['name']}',
                icon: Icons.hub_outlined,
              ),
          ],
        ),
        const SizedBox(height: 14),
        AdminDataTable(
          empty: providers.isEmpty
              ? state.context.l10n.addAProviderFirstThenAdd
              : state.context.l10n.noModelsMatch,
          columns: [
            AdminTableColumn(state.context.l10n.provider, width: 180),
            AdminTableColumn(state.context.l10n.model, width: 260),
            AdminTableColumn(state.context.l10n.purpose, width: 130),
            AdminTableColumn(state.context.l10n.price, width: 260, align: TextAlign.end),
            AdminTableColumn(state.context.l10n.actions, width: 170, align: TextAlign.end),
          ],
          rows: [
            for (final m in shown)
              [
                Row(
                  children: [
                    Icon(
                      _map(m['_provider'])['enabled'] == false
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_done_rounded,
                      size: 18,
                      color: _map(m['_provider'])['enabled'] == false
                          ? Theme.of(state.context).colorScheme.onSurfaceVariant
                          : AppColors.successOf(state.context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _primaryCell(
                        '${_map(m['_provider'])['name']}',
                        _map(m['_provider'])['enabled'] == false
                            ? 'disabled'
                            : 'enabled',
                      ),
                    ),
                  ],
                ),
                _primaryCell(
                  '${m['name'] ?? m['id']}',
                  [
                    if (m['name'] != null) '${m['id']}',
                    if (m['disabled'] == true) 'disabled',
                    if ('${m['source'] ?? ''}'.isNotEmpty)
                      m['markup'] is num
                          ? 'from ${m['source']} +${compactDecimal(_number(m['markup']))}%'
                          : m['unpriced'] == true
                          ? 'from ${m['source']}'
                          : 'from ${m['source']}, priced by hand',
                  ].join(' · '),
                ),
                _Tag(_modelPurpose(m), color: purposeColor[_modelPurpose(m)]),
                AdminText(
                  _modelPriceText(m),
                  textAlign: TextAlign.end,
                  style: m['unpriced'] == true
                      ? TextStyle(
                          color: AppColors.warningOf(state.context),
                          fontWeight: FontWeight.w700,
                        )
                      : null,
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    IconButton(
                      tooltip: m['disabled'] == true
                          ? state.context.l10n.enableModel
                          : state.context.l10n.disableModel,
                      onPressed: () =>
                          state._setModelDisabled(m, m['disabled'] != true),
                      icon: Icon(
                        m['disabled'] == true
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                      ),
                    ),
                    IconButton(
                      tooltip: state.context.l10n.editModel,
                      onPressed: () => state._showModel(
                        providers,
                        provider: _map(m['_provider']),
                        model: m,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                    IconButton(
                      tooltip: state.context.l10n.removeModel,
                      onPressed: () => state._removeModel(m),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    ),
                  ],
                ),
              ],
          ],
        ),
      ],
    );
  }

Future<void> _buildSetModelDisabled(_AppPageContentState state, Map<String, dynamic> model, bool disabled) {
    final provider = _map(model['_provider']);
    return state.widget.onDirectAction('llm', 'llm_provider_set', {
      ...provider,
      'models': [
        for (final m in _listOfMaps(provider['models']))
          if ('${m['id']}' == '${model['id']}')
            ({...m}..remove('disabled'))
              ..addAll({if (disabled) 'disabled': true})
          else
            m,
      ],
    });
  }

Future<void> _buildImportVercel(_AppPageContentState state, List<Map<String, dynamic>> vercel) async {
    final last = [
      for (final p in vercel)
        for (final m in _listOfMaps(p['models']))
          if (m['markup'] is num) _number(m['markup']),
    ];
    final picked = await showAppDialog<(String, double)>(
      context: state.context,
      builder: (_) => _ImportVercelDialog(
        providers: vercel,
        markup: last.isEmpty ? null : last.first.toDouble(),
      ),
    );
    if (picked == null || !state.mounted) return;
    dynamic result;
    try {
      result = await state.widget.onDirectAction('llm', 'llm_import_vercel', {
        'provider_id': picked.$1,
        'markup': picked.$2,
      });
    } catch (_) {
      return; // The console reports the error.
    }
    await state.widget.onRefresh();
    if (!state.mounted) return;
    final r = _map(result);
    final skipped = _map(r['skipped']);
    final needPrice = _stringList(r['need_price']);
    final gone = _stringList(r['gone']);
    await showAppDialog<void>(
      context: state.context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.download_done_rounded),
        title: AdminText(context.l10n.vercelModelsImported),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminText(
                context.l10n.addedUpdatedUnchangedAtVercelS(_integer(r['added']), _integer(r['updated']), _integer(r['unchanged']), compactDecimal(_number(r['markup']))),
              ),
              if (skipped.isNotEmpty) ...[
                const SizedBox(height: 8),
                AdminText(
                  state.context.l10n.skippedList(skipped.entries.map((e) => '${e.value} ${e.key}').join(', ')),
                  style: state._muted(),
                ),
              ],
              if (needPrice.isNotEmpty) ...[
                const SizedBox(height: 8),
                AdminText(
                  context.l10n.needAPriceBeforeTheyAre(needPrice.length, needPrice.take(8).join(', '), needPrice.length > 8 ? '…' : ''),
                  style: TextStyle(color: AppColors.warningOf(context)),
                ),
              ],
              if (gone.isNotEmpty) ...[
                const SizedBox(height: 8),
                AdminText(
                  context.l10n.importedBeforeAreNoLongerListed(gone.length, gone.take(8).join(', '), gone.length > 8 ? '…' : ''),
                  style: state._muted(),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: AdminText(context.l10n.done),
          ),
        ],
      ),
    );
  }

Future<void> _buildShowModel(
  _AppPageContentState state,
    List<Map<String, dynamic>> providers, {
    Map<String, dynamic>? provider,
    Map<String, dynamic>? model,
  }) async {
    final selected =
        provider ??
        providers.firstWhere(
          (p) => '${p['id']}' == state.filter,
          orElse: () => providers.first,
        );
    await showAppDialog<void>(
      context: state.context,
      builder: (_) => _ModelEditorDialog(
        providers: providers,
        provider: selected,
        model: model,
        onSave: (nextProvider) =>
            state.widget.onDirectAction('llm', 'llm_provider_set', nextProvider),
      ),
    );
  }

Future<void> _buildRemoveModel(_AppPageContentState state, Map<String, dynamic> model) async {
    final provider = _map(model['_provider']);
    final confirmed = await showAppDialog<bool>(
      context: state.context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: AdminText(context.l10n.remove2("${model['name'] ?? model['id']}")),
        content: AdminText(
          context.l10n.agentsUsingItWillFallBack("${provider['name']}"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: AdminText(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: AdminText(context.l10n.remove),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await state.widget.onDirectAction('llm', 'llm_provider_set', {
      ...provider,
      'models': _listOfMaps(
        provider['models'],
      ).where((item) => '${item['id']}' != '${model['id']}').toList(),
    });
  }

Widget _buildDecisionPage(_AppPageContentState state) {
    final setting = _map(state.widget.results['llm.llm_decision_get']);
    final providers = _listOfMaps(setting['providers']);
    final enabled = setting['enabled'] == true;
    final providerId = '${setting['provider_id'] ?? ''}';
    final modelId = '${setting['model_id'] ?? ''}';
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          state._settingStatus(setting),
          const SizedBox(height: 16),
          AdminSectionCard(
            title: state.context.l10n.fastDecisionModel,
            icon: Icons.bolt_rounded,
            subtitle: state.context.l10n.appSelectionRoutingProgressAndCompletion,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSwitchCard(
                  icon: Icons.alt_route_rounded,
                  title: enabled ? state.context.l10n.onLabel : state.context.l10n.off,
                  subtitle: enabled
                      ? state.context.l10n.decisionsUseTheFastModelBelow
                      : modelId.isEmpty
                      ? state.context.l10n.pickAProviderAndModelBelow
                      : state.context.l10n.everyAgentDecidesWithItsOwn,
                  value: enabled,
                  onChanged: modelId.isEmpty && !enabled
                      ? null
                      : (value) => state.widget.onDirectAction(
                          'llm',
                          'llm_decision_set',
                          state._decisionBody(setting, enabled: value),
                        ),
                ),
                const SizedBox(height: 20),
                state._modelPicker(
                  slot: 'decision',
                  providers: providers,
                  providerId: providerId,
                  modelId: modelId,
                  modelsOf: (id) => state._decisionModels(providers, id),
                  onSelect: (provider, model) => state.widget.onDirectAction(
                    'llm',
                    'llm_decision_set',
                    state._decisionBody(setting, provider: provider, model: model),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppSwitchCard(
            icon: Icons.verified_user_outlined,
            title: state.context.l10n.autoApproveLowRiskCalls,
            subtitle:
                state.context.l10n.everyOtherActionStillWaitsFor,
            value: setting['auto_approve'] == true,
            onChanged: (value) => state.widget.onDirectAction(
              'llm',
              'llm_decision_set',
              state._decisionBody(setting, autoApprove: value),
            ),
          ),
        ],
      ),
    );
  }

Widget _buildImageModelPage(_AppPageContentState state) {
    final setting = _map(state.widget.results['llm.llm_image_get']);
    final providers = _listOfMaps(setting['providers']);
    final enabled = setting['enabled'] == true;
    final providerId = '${setting['provider_id'] ?? ''}';
    final modelId = '${setting['model_id'] ?? ''}';
    Map<String, dynamic> body({bool? on, String? provider, String? model}) => {
      'enabled': on ?? enabled,
      'provider_id': provider ?? providerId,
      'model_id': model ?? modelId,
    };
    List<Map<String, dynamic>> imageModels(String id) => _listOfMaps(
      providers.cast<Map<String, dynamic>?>().firstWhere(
        (p) => '${p?['id']}' == id,
        orElse: () => null,
      )?['image_models'],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          state._settingStatus(setting),
          const SizedBox(height: 16),
          AdminSectionCard(
            title: state.context.l10n.imageModel,
            icon: Icons.image_rounded,
            subtitle:
                state.context.l10n.agentsMakeImagesThroughThePlatform,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSwitchCard(
                  icon: Icons.image_outlined,
                  title: enabled ? state.context.l10n.onLabel : state.context.l10n.off,
                  subtitle: enabled
                      ? state.context.l10n.imagesAreMadeWithTheModel
                      : modelId.isEmpty
                      ? state.context.l10n.pickAProviderAndModelBelow2
                      : state.context.l10n.agentsCannotMakeImages,
                  value: enabled,
                  onChanged: modelId.isEmpty && !enabled
                      ? null
                      : (value) => state.widget.onDirectAction(
                          'llm',
                          'llm_image_set',
                          body(on: value),
                        ),
                ),
                const SizedBox(height: 20),
                state._modelPicker(
                  slot: 'image',
                  providers: providers,
                  providerId: providerId,
                  modelId: modelId,
                  modelsOf: imageModels,
                  onSelect: (provider, model) => state.widget.onDirectAction(
                    'llm',
                    'llm_image_set',
                    body(provider: provider, model: model),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

Widget _buildVoicePage(_AppPageContentState state) {
    final setting = _map(state.widget.results['llm.llm_voice_get']);
    final roles = _map(setting['roles']);
    final providers = _listOfMaps(setting['providers']);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminSectionCard(
            title: state.context.l10n.liveVoice,
            icon: Icons.record_voice_over_rounded,
            subtitle:
                state.context.l10n.powersTalkOnTheHomeDecillion,
            child: AdminText(
              providers.isEmpty
                  ? state.context.l10n.noEnabledLlmProviderWithAn
                  : state.context.l10n.eachRoleNeedsAModelMarked,
              style: Theme.of(state.context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(state.context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 16),
          state._voiceRoleCard(
            role: 'transcription',
            title: state.context.l10n.transcriptionStt,
            icon: Icons.mic_none_rounded,
            subtitle:
                state.context.l10n.turnsThePersonSSpokenAudio,
            roles: roles,
            providers: providers,
            showVoiceName: false,
          ),
          const SizedBox(height: 16),
          state._voiceRoleCard(
            role: 'speech',
            title: state.context.l10n.speechTts,
            icon: Icons.volume_up_outlined,
            subtitle:
                state.context.l10n.speaksBuddySReplyAloudMark,
            roles: roles,
            providers: providers,
            showVoiceName: true,
          ),
          const SizedBox(height: 16),
          state._voiceRoleCard(
            role: 'live',
            title: state.context.l10n.liveRealtime,
            icon: Icons.stream_rounded,
            subtitle:
                state.context.l10n.optionalEndToEndRealtimeModel,
            roles: roles,
            providers: providers,
            showVoiceName: true,
          ),
        ],
      ),
    );
  }

Widget _buildVoiceRoleCard(_AppPageContentState state, {
    required String role,
    required String title,
    required IconData icon,
    required String subtitle,
    required Map<String, dynamic> roles,
    required List<Map<String, dynamic>> providers,
    required bool showVoiceName,
  }) {
    final r = _map(roles[role]);
    final enabled = r['enabled'] == true;
    final active = r['active'] == true;
    final providerId = '${r['provider_id'] ?? ''}';
    final modelId = '${r['model_id'] ?? ''}';
    final voice = '${r['voice'] ?? ''}';
    final status = '${r['status'] ?? ''}';
    Map<String, dynamic> body({
      bool? on,
      String? provider,
      String? model,
      String? voiceName,
    }) =>
        {
          'role': role,
          'enabled': on ?? enabled,
          'provider_id': provider ?? providerId,
          'model_id': model ?? modelId,
          'voice': voiceName ?? voice,
        };
    List<Map<String, dynamic>> roleModels(String id) {
      final p = providers.cast<Map<String, dynamic>?>().firstWhere(
            (x) => '${x?['id']}' == id,
            orElse: () => null,
          );
      final byRole = _map(p?['models']);
      return _listOfMaps(byRole[role]);
    }

    return AdminSectionCard(
      title: title,
      icon: icon,
      subtitle: subtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (status.isNotEmpty) ...[
            AdminText(
              status,
              style: Theme.of(state.context).textTheme.bodySmall?.copyWith(
                    color: active
                        ? Theme.of(state.context).colorScheme.primary
                        : Theme.of(state.context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
          ],
          AppSwitchCard(
            icon: icon,
            title: enabled ? (active ? 'On' : 'On, but unusable') : state.context.l10n.off,
            subtitle: enabled
                ? (active
                    ? 'This role uses the model below.'
                    : 'Enabled, but the model is missing or misconfigured — check Providers and Models.')
                : modelId.isEmpty
                    ? state.context.l10n.pickAProviderAndModelBelow3
                    : state.context.l10n.roleIsOffTalkWillNot,
            value: enabled,
            onChanged: modelId.isEmpty && !enabled
                ? null
                : (value) => state.widget.onDirectAction(
                      'llm',
                      'llm_voice_set',
                      body(on: value),
                    ),
          ),
          const SizedBox(height: 20),
          state._modelPicker(
            slot: 'voice-$role',
            providers: providers,
            providerId: providerId,
            modelId: modelId,
            modelsOf: roleModels,
            onSelect: (provider, model) => state.widget.onDirectAction(
              'llm',
              'llm_voice_set',
              body(on: true, provider: provider, model: model),
            ),
          ),
          if (showVoiceName) ...[
            const SizedBox(height: 18),
            TextFormField(
              key: ValueKey('voice-name-$role-$voice'),
              initialValue: voice,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: state.context.l10n.voiceNameOptional,
                hintText: state.context.l10n.afHeartAlloyPuck,
                border: const OutlineInputBorder(),
                helperText: state.context.l10n.pressEnterToSaveLeaveBlank,
              ),
              onFieldSubmitted: (value) => state.widget.onDirectAction(
                'llm',
                'llm_voice_set',
                body(voiceName: value.trim()),
              ),
            ),
          ],
        ],
      ),
    );
  }

Widget _buildModelPicker(_AppPageContentState state, {
    required String slot,
    required List<Map<String, dynamic>> providers,
    required String providerId,
    required String modelId,
    required List<Map<String, dynamic>> Function(String providerId) modelsOf,
    required void Function(String providerId, String modelId) onSelect,
    bool allowNone = false,
  }) {
    final picked = state._pickedProvider[slot];
    final shownProvider = picked ?? providerId;
    final models = modelsOf(shownProvider);
    final shownModel = picked != null ? '' : modelId;
    List<AppChoice<String>> choices(
      List<Map<String, dynamic>> options,
      String value,
      IconData icon,
    ) => [
      for (final o in options)
        AppChoice('${o['id']}', '${o['name'] ?? o['id']}', icon: icon),
      if (value.isNotEmpty && !options.any((o) => '${o['id']}' == value))
        AppChoice(
          value,
          '$value (unavailable)',
          icon: Icons.warning_amber_rounded,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppChoiceField<String>(
          label: state.context.l10n.provider,
          value: shownProvider,
          onChanged: (v) {
            if (v == shownProvider) return;
            final offered = modelsOf(v);
            if (v.isEmpty || offered.isNotEmpty) {
              state.setState(() => state._pickedProvider.remove(slot));
              onSelect(v, v.isEmpty ? '' : '${offered.first['id']}');
            } else {
              state.setState(() => state._pickedProvider[slot] = v);
            }
          },
          choices: [
            if (allowNone)
              AppChoice(
                '',
                state.context.l10n.noneNotUsed,
                icon: Icons.do_not_disturb_on_outlined,
              ),
            ...choices(providers, shownProvider, Icons.hub_outlined),
          ],
        ),
        if (shownProvider.isNotEmpty) ...[
          const SizedBox(height: 18),
          AppChoiceField<String>(
            label: state.context.l10n.model,
            hint: models.isEmpty
                ? state.context.l10n.thisProviderOffersNoModelFor
                : null,
            value: shownModel,
            onChanged: (v) {
              if (v == shownModel) return;
              state.setState(() => state._pickedProvider.remove(slot));
              onSelect(shownProvider, v);
            },
            choices: choices(models, shownModel, Icons.memory_rounded),
          ),
        ],
      ],
    );
  }

Widget _buildMemoryModelsPage(_AppPageContentState state) {
    final setting = _map(state.widget.results['llm.llm_memory_get']);
    final providers = _listOfMaps(setting['providers']);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          state._settingStatus(setting),
          const SizedBox(height: 16),
          state._memorySlot(
            title: state.context.l10n.memoryChatModel,
            icon: Icons.edit_note_rounded,
            hint:
                state.context.l10n.readsEachFinishedConversationAndWrites,
            providers: providers,
            setting: setting,
            providerKey: 'chat_provider_id',
            modelKey: 'chat_model_id',
            listKey: 'chat_models',
            active: setting['chat_active'],
          ),
          const SizedBox(height: 16),
          state._memorySlot(
            title: state.context.l10n.embeddingModel,
            icon: Icons.scatter_plot_rounded,
            hint:
                state.context.l10n.turnsMemoriesIntoVectorsSoAgents,
            providers: providers,
            setting: setting,
            providerKey: 'embedding_provider_id',
            modelKey: 'embedding_model_id',
            listKey: 'embedding_models',
            active: setting['embedding_active'],
            confirm: true,
          ),
          const SizedBox(height: 14),
          AdminText(
            state.context.l10n.projectsPayForMemoryTokenUse,
            style: state._muted(),
          ),
        ],
      ),
    );
  }

Widget _buildMemorySlot(_AppPageContentState state, {
    required String title,
    required IconData icon,
    required String hint,
    required List<Map<String, dynamic>> providers,
    required Map<String, dynamic> setting,
    required String providerKey,
    required String modelKey,
    required String listKey,
    dynamic active,
    bool confirm = false,
  }) {
    final providerId = '${setting[providerKey] ?? ''}';
    List<Map<String, dynamic>> modelsOf(String id) {
      final provider = providers.cast<Map<String, dynamic>?>().firstWhere(
        (p) => '${p?['id']}' == id,
        orElse: () => null,
      );
      return _listOfMaps(provider?[listKey] ?? provider?['models']);
    }

    Future<void> save(Map<String, dynamic> body) async {
      if (confirm &&
          !await state._confirm(
            state.context.l10n.reIndexEveryProject,
            state.context.l10n.changingTheEmbeddingModelRebuildsEvery,
            state.context.l10n.changeModel,
          )) {
        return;
      }
      await state.widget.onDirectAction('llm', 'llm_memory_set', body);
    }

    return AdminSectionCard(
      title: title,
      icon: icon,
      subtitle: hint,
      trailing: active == null
          ? null
          : AdminStatusPill(active == true ? 'active' : 'off'),
      child: state._modelPicker(
        slot: providerKey,
        allowNone: true,
        providers: providers,
        providerId: providerId,
        modelId: '${setting[modelKey] ?? ''}',
        modelsOf: modelsOf,
        onSelect: (provider, model) => save({
          ...state._memoryBody(setting),
          providerKey: provider,
          modelKey: model,
        }),
      ),
    );
  }

Widget _buildSettingStatus(_AppPageContentState state, Map<String, dynamic> setting) {
    final scheme = Theme.of(state.context).colorScheme;
    final active = setting['active'] == true;
    final partly =
        !active &&
        (setting['chat_active'] == true || setting['embedding_active'] == true);
    final color = active
        ? AppColors.successOf(state.context)
        : partly
        ? AppColors.warningOf(state.context)
        : scheme.onSurfaceVariant;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppShape.innerOf(state.context)),
      ),
      child: Row(
        children: [
          Icon(
            active
                ? Icons.check_circle_rounded
                : partly
                ? Icons.timelapse_rounded
                : Icons.pause_circle_outline_rounded,
            color: color,
            size: 28,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminText(
                  active
                      ? state.context.l10n.inEffect
                      : partly
                      ? state.context.l10n.partlyInEffect
                      : state.context.l10n.notInEffect,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                AdminText(
                  '${setting['status'] ?? 'No status from the node.'}',
                  style: state._muted(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

Map<String, dynamic> _buildDecisionBody(
  _AppPageContentState state,
    Map<String, dynamic> setting, {
    bool? enabled,
    String? provider,
    String? model,
    bool? autoApprove,
  }) => {
    'enabled': enabled ?? setting['enabled'] == true,
    'provider_id': provider ?? setting['provider_id'] ?? '',
    'model_id': model ?? setting['model_id'] ?? '',
    'auto_approve': autoApprove ?? setting['auto_approve'] == true,
  };

Map<String, dynamic> _buildMemoryBody(_AppPageContentState state, Map<String, dynamic> setting) => {
    'chat_provider_id': setting['chat_provider_id'] ?? '',
    'chat_model_id': setting['chat_model_id'] ?? '',
    'embedding_provider_id': setting['embedding_provider_id'] ?? '',
    'embedding_model_id': setting['embedding_model_id'] ?? '',
  };

List<Map<String, dynamic>> _buildDecisionModels(
  _AppPageContentState state,
    List<Map<String, dynamic>> providers,
    String providerId,
  ) {
    final provider = providers.cast<Map<String, dynamic>?>().firstWhere(
      (p) => '${p?['id']}' == providerId,
      orElse: () => null,
    );
    return _listOfMaps(provider?['decision_models'] ?? provider?['models']);
  }
