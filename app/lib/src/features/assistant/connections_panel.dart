import 'package:flutter/material.dart';

import '../../app_dependencies.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_inputs.dart' show AppChoice;
import '../../shared/widgets/overlay_panels.dart';
import '../../shared/widgets/settings_kit.dart';
import '../../shared/widgets/sky_ui.dart';
import 'assistant_common.dart';

/// Where the person reaches their assistant and what it does on its own:
/// Slack, Teams and SMS, background research and the morning brief. Accounts
/// like Google are apps: they are added and connected in Apps.
class ConnectionsPanel extends StatelessWidget {
  const ConnectionsPanel({
    super.key,
    required this.dependencies,
    this.embedded = false,
  });
  final AppDependencies dependencies;

  /// Draw the channels in the settings page instead of their own screen.
  final bool embedded;

  static const _channelNames = {
    'telegram': 'Telegram',
    'slack': 'Slack',
    'teams': 'Microsoft Teams',
    'twilio': 'SMS',
  };

  Future<Map<String, dynamic>> _load() async {
    final service = dependencies.service;
    Future<Map<String, dynamic>> safe(String ns, String action) => service
        .invokeAction(ns, action)
        .then(jsonMap)
        .catchError((_) => <String, dynamic>{'missing': true});
    final results = await Future.wait([
      safe('google', 'status'),
      safe('channels', 'status'),
      safe('proactive', 'settings_get'),
    ]);
    return {
      'google': results[0],
      'channels': results[1],
      'proactive': results[2],
    };
  }

  @override
  Widget build(BuildContext context) => LoadedPanel(
    title: context.l10n.connections,
    embedded: embedded,
    load: _load,
    build: (context, data, reload) {
      final channels = jsonMap(data['channels']);
      final settings = jsonMap(jsonMap(data['proactive'])['settings']);
      if (embedded) {
        return _embeddedBody(context, channels, settings, reload);
      }
      final children = <Widget>[
        PanelSection(
          title: context.l10n.gmailCalendarAndOtherAccounts,
          children: [
            Text(
              context.l10n.accountsAreAppsAddGoogleOr,
            ),
          ],
        ),
        if (channels['missing'] != true) _channels(context, channels, reload),
        if (settings.isNotEmpty) _proactive(context, settings, reload),
        const SizedBox(height: 32),
      ];
      return ListView(children: children);
    },
  );

  Widget _channels(
    BuildContext context,
    Map<String, dynamic> c,
    Future<void> Function() reload,
  ) {
    final offered = jsonMap(c['offered']);
    final bindings = jsonList(c['bindings']);
    final available = _channelNames.keys
        .where((k) => offered[k] == true)
        .toList();
    return PanelSection(
      title: context.l10n.telegramSlackTeamsAndSms,
      subtitle:
          context.l10n.talkToYourAgentsAnswerApprovals,
      children: [
        if (available.isEmpty)
          Text(
            context.l10n.noneSetUpOnThisNode,
          ),
        for (final b in bindings)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.forum_outlined),
            title: Text(
              '${_channelNames[b['provider']] ?? b['provider']} · ${'${b['name'] ?? ''}'.isNotEmpty ? b['name'] : b['external']}',
            ),
            subtitle: Text(context.l10n.sendMeBriefsAndFinishedTasks),
            value: b['notify'] == true,
            onChanged: (v) async {
              final out = await runAction(
                context,
                dependencies,
                'channels',
                'binding_set',
                {'id': b['id'], 'notify': v},
              );
              if (out != null) await reload();
            },
          ),
        for (final b in bindings)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () async {
                final out = await runAction(
                  context,
                  dependencies,
                  'channels',
                  'unlink',
                  {'id': b['id']},
                  'Unlinked',
                );
                if (out != null) await reload();
              },
              child: Text(
                context.l10n.unlink("${_channelNames[b['provider']] ?? b['provider']}"),
              ),
            ),
          ),
        if (available.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.add_link_rounded),
              label: Text(context.l10n.linkAnAccount),
              onPressed: () => _linkAccount(context, available, reload),
            ),
          ),
      ],
    );
  }

  Widget _embeddedBody(
    BuildContext context,
    Map<String, dynamic> channels,
    Map<String, dynamic> proactive,
    Future<void> Function() reload,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final offered = jsonMap(channels['offered']);
    final bindings = jsonList(channels['bindings']);
    final available = _channelNames.keys
        .where((k) => offered[k] == true)
        .toList();
    String nameOf(Map<String, dynamic> b) =>
        _channelNames[b['provider']] ?? '${b['provider']}';
    final hasChannels = channels['missing'] != true;

    Future<void> saveProactive(Map<String, dynamic> change) async {
      final out =
          await runAction(context, dependencies, 'proactive', 'settings_set', {
            'research': proactive['research'] == true,
            'interval_hours': proactive['interval_hours'] ?? 6,
            ...change,
          });
      if (out != null) await reload();
    }

    final hours = (proactive['interval_hours'] as num?)?.toInt() ?? 6;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsCard(
          caption: context.l10n.gmailCalendarAndOtherAccounts,
          child: Text(
            context.l10n.accountsAreAppsAddGoogleOr,
            style: TextStyle(height: 1.45, color: scheme.onSurfaceVariant),
          ),
        ),
        if (hasChannels)
          SettingsGroup(
            caption: context.l10n.telegramSlackTeamsAndSms,
            footer: bindings.isEmpty && available.isNotEmpty
                ? context.l10n.talkToYourAgentsAnswerApprovals
                : null,
            children: [
              if (available.isEmpty && bindings.isEmpty)
                SettingsEmpty(
                  icon: Icons.forum_outlined,
                  title: context.l10n.noChannelsOnThisNode,
                  message: context.l10n.anAdministratorAddsThemUnderAdmin,
                ),
              for (final b in bindings) ...[
                QuietSwitchTile(
                  icon: Icons.forum_outlined,
                  label:
                      '${nameOf(b)} · ${'${b['name'] ?? ''}'.isNotEmpty ? b['name'] : b['external']}',
                  subtitle: context.l10n.sendMeBriefsAndFinishedTasks,
                  value: b['notify'] == true,
                  onChanged: (v) async {
                    final out = await runAction(
                      context,
                      dependencies,
                      'channels',
                      'binding_set',
                      {'id': b['id'], 'notify': v},
                    );
                    if (out != null) await reload();
                  },
                ),
                QuietTile(
                  icon: Icons.link_off_rounded,
                  danger: true,
                  label: context.l10n.unlink2(nameOf(b)),
                  onTap: () async {
                    final out = await runAction(
                      context,
                      dependencies,
                      'channels',
                      'unlink',
                      {'id': b['id']},
                      'Unlinked',
                    );
                    if (out != null) await reload();
                  },
                ),
              ],
              if (available.isNotEmpty)
                QuietTile(
                  icon: Icons.add_link_rounded,
                  label: context.l10n.linkAnAccount,
                  subtitle: available.map((k) => _channelNames[k]).join(', '),
                  onTap: () => _linkAccount(context, available, reload),
                ),
            ],
          ),
        if (proactive.isNotEmpty)
          SettingsGroup(
            caption: context.l10n.onItsOwn,
            footer:
                '${'${proactive['last_result'] ?? ''}'.isNotEmpty ? 'Last look: ${proactive['last_result']}\n' : ''}'
                'What your assistant does while you are away. It only reads: '
                'anything else waits for you.',
            children: [
              QuietSwitchTile(
                icon: Icons.wb_twilight_rounded,
                label: context.l10n.morningBrief,
                subtitle:
                    context.l10n.onceADayWhatNeedsYou,
                value: proactive['brief_off'] != true,
                onChanged: (v) => saveProactive({'brief_off': !v}),
              ),
              QuietSwitchTile(
                icon: Icons.travel_explore_rounded,
                label: context.l10n.backgroundResearch,
                subtitle: context.l10n.lookForThingsWorthDoingAnd,
                value: proactive['research'] == true,
                onChanged: (v) => saveProactive({'research': v}),
              ),
              if (proactive['research'] == true)
                SettingsChoiceRow<int>(
                  icon: Icons.schedule_rounded,
                  label: context.l10n.lookEvery,
                  value: hours,
                  choices: [
                    AppChoice(3, context.l10n.n3Hours),
                    AppChoice(6, context.l10n.n6Hours),
                    AppChoice(12, context.l10n.n12Hours),
                    AppChoice(24, context.l10n.onceADay),
                  ],
                  onChanged: (h) => saveProactive({'interval_hours': h}),
                ),
            ],
          ),
      ],
    );
  }

  Future<void> _linkAccount(
    BuildContext context,
    List<String> available,
    Future<void> Function() reload,
  ) async {
    final out = await runAction(context, dependencies, 'channels', 'link_code');
    if (out == null || !context.mounted) return;
    await showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.linkAnAccount),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.sendThisToTheBuddyApp(available.map((k) => _channelNames[k]).join(', '), "${out['expires_in_minutes'] ?? 10}"),
            ),
            const SizedBox(height: 12),
            SelectableText(
              '${out['send']}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            if ('${out['url'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(context.l10n.orForTelegramOpenThisLink),
              const SizedBox(height: 4),
              SelectableText('${out['url']}'),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.done),
          ),
        ],
      ),
    );
    await reload();
  }

  Widget _proactive(
    BuildContext context,
    Map<String, dynamic> s,
    Future<void> Function() reload,
  ) {
    Future<void> save(Map<String, dynamic> change) async {
      final out =
          await runAction(context, dependencies, 'proactive', 'settings_set', {
            'research': s['research'] == true,
            'interval_hours': s['interval_hours'] ?? 6,
            ...change,
          });
      if (out != null) await reload();
    }

    final hours = (s['interval_hours'] as num?)?.toInt() ?? 6;
    return PanelSection(
      title: context.l10n.onItsOwn,
      subtitle:
          context.l10n.whatYourAssistantDoesWhileYou2,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.morningBrief),
          subtitle: Text(
            context.l10n.onceADayWhatNeedsYou2,
          ),
          value: s['brief_off'] != true,
          onChanged: (v) => save({'brief_off': !v}),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.backgroundResearch),
          subtitle: Text(
            context.l10n.everyHoursLookForThingsWorth(hours),
          ),
          value: s['research'] == true,
          onChanged: (v) => save({'research': v}),
        ),
        if (s['research'] == true)
          Wrap(
            spacing: 6,
            children: [
              for (final h in const [3, 6, 12, 24])
                ChoiceChip(
                  label: Text('${h}h'),
                  selected: hours == h,
                  onSelected: (_) => save({'interval_hours': h}),
                ),
            ],
          ),
        if ('${s['last_result'] ?? ''}'.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              context.l10n.lastLook("${s['last_result']}"),
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }
}
