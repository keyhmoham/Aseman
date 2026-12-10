import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_dependencies.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/theme_roles.dart';
import '../../../shared/widgets/app_inputs.dart';
import '../../../shared/widgets/glass_surface.dart';
import '../../../shared/widgets/overlay_panels.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../assistant/assistant_common.dart';
import '../../assistant/governance_views.dart';
import 'admin_widgets.dart';

/// The admin console's governance, connection and enterprise pages. Each is
/// self-contained: it loads its own settings and saves them with the node's
/// admin actions.

Widget adminPolicyPage(AppDependencies deps) =>
    _Padded(PolicyEditor(dependencies: deps));

Widget adminAuditPage(AppDependencies deps) =>
    _Padded(AuditView(dependencies: deps));

Widget adminHostAccessPage(AppDependencies deps) =>
    _Padded(_HostAccessAdmin(deps));

/// Connector apps: apps whose people connect an account of their own
/// (Google, through this node's OAuth client; Composio and Arcade, through
/// a connector hub). Set up here, they are listed in the Apps catalog like
/// any app, and people add and connect them from Apps.
Widget adminConnectorAppsPage(AppDependencies deps) => _Padded(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GoogleAdmin(deps),
          const SizedBox(height: 16),
          _BrokersAdmin(deps),
        ],
      ),
    );

Widget adminChannelsPage(AppDependencies deps) => _Padded(_ChannelsAdmin(deps));

Widget adminSsoPage(AppDependencies deps) => _Padded(_SsoAdmin(deps));

Widget adminDirectoryPage(AppDependencies deps) =>
    _Padded(_DirectoryAdmin(deps));

class _Padded extends StatelessWidget {
  const _Padded(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gutter = MediaQuery.sizeOf(context).width < 600 ? 16.0 : 28.0;
    return ListView(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 48),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: child,
        ),
      ],
    );
  }
}

/// A settings form that loads once and saves with one action.
abstract class _Form extends StatefulWidget {
  const _Form(this.deps);
  final AppDependencies deps;
}

abstract class _FormState<T extends _Form> extends State<T> {
  Map<String, dynamic>? data;
  String error = '';

  Future<Map<String, dynamic>> fetch();

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final out = await fetch();
      if (mounted) {
        setState(() {
          data = out;
          error = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    }
  }

  Future<Map<String, dynamic>?> call(
    String ns,
    String action,
    Map<String, dynamic> body, [
    String? done,
  ]) async {
    final out = await runAction(context, widget.deps, ns, action, body, done);
    if (out != null) await reload();
    return out;
  }

  Widget body(Map<String, dynamic> data);

  @override
  Widget build(BuildContext context) {
    if (error.isNotEmpty && data == null) {
      return AdminEmptyState(
        context.l10n.couldNotLoad,
        error,
        icon: Icons.cloud_off_rounded,
      );
    }
    if (data == null) return const SkeletonList(itemCount: 4);
    return body(data!);
  }
}

Widget _field(
  TextEditingController c,
  String label, {
  String? help,
  bool secret = false,
  int lines = 1,
}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: secret,
        minLines: secret ? 1 : lines,
        maxLines: secret ? 1 : lines,
        decoration: InputDecoration(
          labelText: label,
          helperText: help,
          alignLabelWithHint: lines > 1,
        ),
      ),
    );

Widget _copyable(BuildContext context, String label, String value) {
  final scheme = Theme.of(context).colorScheme;
  final text = value.trim().isEmpty ? '—' : value;
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: GlassSurface(
      borderRadius: BorderRadius.circular(AppShape.innerOf(context)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminText(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    text,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (value.trim().isNotEmpty)
              IconButton(
                tooltip: context.l10n.copy,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: value));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: AdminText(context.l10n.copied)),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
              ),
          ],
        ),
      ),
    ),
  );
}

List<String> _list(String text) => text
    .split(RegExp(r'[\s,]+'))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();

/// The node's switch for agents on people's own computers: the highest
/// access the node can give, off by default.
class _HostAccessAdmin extends _Form {
  const _HostAccessAdmin(super.deps);
  @override
  State<_HostAccessAdmin> createState() => _HostAccessAdminState();
}

class _HostAccessAdminState extends _FormState<_HostAccessAdmin> {
  @override
  Future<Map<String, dynamic>> fetch() async => jsonMap(
        await widget.deps.service.invokeAction('hostaccess', 'admin_get'),
      );

  Future<void> _set(bool on) async {
    if (on) {
      final sure = await showAppDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: AdminText(context.l10n.letAgentsUsePeopleSOwn),
          content: AdminText(
            context.l10n.peopleCouldThenConnectTheirComputer,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: AdminText(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: AdminText(context.l10n.turnOn),
            ),
          ],
        ),
      );
      if (sure != true) return;
    }
    await call(
      'hostaccess',
      'admin_set',
      {'host_enabled': on},
      on ? 'Host access on' : 'Host access off: every computer is disconnected',
    );
  }

  @override
  Widget body(Map<String, dynamic> d) {
    final on = jsonMap(d['settings'])['host_enabled'] == true;
    final connected = d['connected_hosts'] ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSectionCard(
          title: context.l10n.hostAccess,
          icon: Icons.computer_rounded,
          subtitle:
              context.l10n.byDefaultAgentsWorkOnlyOn,
          child: Column(
            children: [
              AppSwitchCard(
                icon: on
                    ? Icons.warning_amber_rounded
                    : Icons.shield_outlined,
                title: context.l10n.agentsMayUsePeopleSOwn,
                subtitle: on
                    ? context.l10n.onComputersConnectedTurningItOff('$connected')
                    : context.l10n.offTheDefaultAgentsStayOn,
                value: on,
                onChanged: _set,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GoogleAdmin extends _Form {
  const _GoogleAdmin(super.deps);
  @override
  State<_GoogleAdmin> createState() => _GoogleAdminState();
}

class _GoogleAdminState extends _FormState<_GoogleAdmin> {
  final clientId = TextEditingController();
  final secret = TextEditingController();
  bool enabled = false;

  @override
  Future<Map<String, dynamic>> fetch() async {
    final out = jsonMap(
      await widget.deps.service.invokeAction('google', 'admin_get'),
    );
    clientId.text = '${out['client_id'] ?? ''}';
    enabled = out['enabled'] == true;
    return out;
  }

  @override
  void dispose() {
    clientId.dispose();
    secret.dispose();
    super.dispose();
  }

  @override
  Widget body(Map<String, dynamic> d) => AdminSectionCard(
        title: 'Google',
        icon: Icons.mail_outline_rounded,
        subtitle:
            context.l10n.peopleConnectTheirOwnGmailAnd,
        trailing: enabled
            ? const AdminStatusPill('live')
            : const AdminStatusPill('disabled'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (d['fake'] == true)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassSurface(
                  color: ThemeRoles.selectedFill(context),
                  borderRadius: BorderRadius.circular(AppShape.innerOf(context)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: AdminText(
                      context.l10n.talkingToAFakeGoogleDecillion,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ),
            _copyable(
              context,
              context.l10n.authorizedRedirectUriAddItTo,
              '${d['redirect_uri'] ?? ''}',
            ),
            _copyable(
              context,
              context.l10n.scopes,
              jsonStrings(d['scopes']).join('\n'),
            ),
            const SizedBox(height: 4),
            AppSwitchCard(
              icon: Icons.hub_rounded,
              title: context.l10n.offerGoogleToPeople,
              subtitle: enabled
                  ? context.l10n.shownInAppsSoPeopleCan
                  : context.l10n.hiddenUntilYouTurnItOn,
              value: enabled,
              onChanged: (v) => setState(() => enabled = v),
            ),
            const SizedBox(height: 14),
            _field(clientId, context.l10n.clientId2),
            _field(
              secret,
              context.l10n.clientSecret,
              secret: true,
              help: d['has_secret'] == true
                  ? context.l10n.savedLeaveEmptyToKeepIt
                  : null,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                onPressed: () => call('google', 'admin_set', {
                  'enabled': enabled,
                  'client_id': clientId.text.trim(),
                  if (secret.text.isNotEmpty) 'client_secret': secret.text,
                }, 'Saved').then((_) => secret.clear()),
                icon: const Icon(Icons.save_rounded, size: 18),
                label: AdminText(context.l10n.saveGoogle),
              ),
            ),
          ],
        ),
      );
}

class _ChannelsAdmin extends _Form {
  const _ChannelsAdmin(super.deps);
  @override
  State<_ChannelsAdmin> createState() => _ChannelsAdminState();
}

class _ChannelsAdminState extends _FormState<_ChannelsAdmin> {
  // Per provider: which fields it takes, with their labels.
  static const _providers = {
    'slack': (
      'Slack',
      Icons.tag_rounded,
      [
        ('app_id', 'App ID', false, null),
        ('secret', 'Signing secret', true, null),
        ('token', 'Bot token (xoxb-…)', true, null),
      ],
    ),
    'teams': (
      'Microsoft Teams',
      Icons.groups_rounded,
      [
        ('app_id', 'Bot app ID', false, null),
        ('tenant', 'Tenant ID', false, 'Empty for any tenant'),
        ('secret', 'App password', true, null),
      ],
    ),
    'twilio': (
      'SMS (Twilio)',
      Icons.sms_rounded,
      [
        ('app_id', 'Account SID', false, null),
        ('from', 'From number (+1…)', false, null),
        ('token', 'Auth token', true, null),
      ],
    ),
  };

  final controllers = <String, TextEditingController>{};
  final enabled = <String, bool>{};

  TextEditingController _c(String provider, String field) =>
      controllers.putIfAbsent('$provider.$field', TextEditingController.new);

  @override
  Future<Map<String, dynamic>> fetch() async {
    final out = jsonMap(
      await widget.deps.service.invokeAction('channels', 'admin_get'),
    );
    for (final p in _providers.keys) {
      final st = jsonMap(out[p]);
      enabled[p] = st['enabled'] == true;
      for (final f in const ['app_id', 'from', 'tenant']) {
        _c(p, f).text = '${st[f] ?? ''}';
      }
    }
    return out;
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget body(Map<String, dynamic> d) {
    final endpoints = jsonMap(d['endpoints']);
    final base = widget.deps.service.client.baseUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminText(
          context.l10n.peopleLinkTheirTelegramSlackTeams,
          style: TextStyle(
            fontSize: 13,
            height: 1.35,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: 'Telegram',
          icon: Icons.send_rounded,
          trailing: jsonMap(d['telegram'])['enabled'] == true
              ? const AdminStatusPill('live')
              : const AdminStatusPill('disabled'),
          child: AdminText(
            jsonMap(d['telegram'])['enabled'] == true
                ? context.l10n.theBotIsSetUpIn("${jsonMap(d['telegram'])['app_id']}")
                : context.l10n.setDecillionTelegramBotTokenDecillion,
          ),
        ),
        const SizedBox(height: 12),
        for (final p in _providers.entries) ...[
          AdminSectionCard(
            title: p.value.$1,
            icon: p.value.$2,
            trailing: (enabled[p.key] ?? false)
                ? const AdminStatusPill('live')
                : const AdminStatusPill('disabled'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSwitchCard(
                  icon: p.value.$2,
                  title: context.l10n.onLabel,
                  subtitle: (enabled[p.key] ?? false)
                      ? context.l10n.peopleCanLinkThisChannel
                      : context.l10n.notOfferedUntilYouTurnIt,
                  value: enabled[p.key] ?? false,
                  onChanged: (v) => setState(() => enabled[p.key] = v),
                ),
                const SizedBox(height: 14),
                for (final f in p.value.$3)
                  _field(
                    _c(p.key, f.$1),
                    f.$2,
                    secret: f.$3,
                    help: f.$3 &&
                            (jsonMap(d[p.key])[f.$1 == 'secret'
                                    ? 'has_secret'
                                    : 'has_token'] ==
                                true)
                        ? context.l10n.savedLeaveEmptyToKeepIt
                        : f.$4,
                  ),
                if (p.key == 'slack') ...[
                  _copyable(
                    context,
                    context.l10n.eventSubscriptionsUrl,
                    '$base${endpoints['slack'] ?? ''}',
                  ),
                  _copyable(
                    context,
                    context.l10n.interactivityUrl,
                    '$base${endpoints['slack_actions'] ?? ''}',
                  ),
                ] else
                  _copyable(
                    context,
                    p.key == 'teams'
                        ? context.l10n.messagingEndpoint
                        : context.l10n.incomingMessageWebhook,
                    '$base${endpoints[p.key] ?? ''}',
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    onPressed: () {
                      final body = <String, dynamic>{
                        'provider': p.key,
                        'enabled': enabled[p.key] ?? false,
                      };
                      for (final f in p.value.$3) {
                        final v = _c(p.key, f.$1).text.trim();
                        if (!f.$3 || v.isNotEmpty) body[f.$1] = v;
                      }
                      call('channels', 'admin_set', body, 'Saved').then((_) {
                        for (final f in p.value.$3.where((f) => f.$3)) {
                          _c(p.key, f.$1).clear();
                        }
                      });
                    },
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: AdminText(context.l10n.save2(p.value.$1)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _BrokersAdmin extends _Form {
  const _BrokersAdmin(super.deps);
  @override
  State<_BrokersAdmin> createState() => _BrokersAdminState();
}

class _BrokersAdminState extends _FormState<_BrokersAdmin> {
  @override
  /// Expo has no tools.broker_presets / broker_add.
  Future<Map<String, dynamic>> fetch() async => const {'brokers': <dynamic>[]};

  Future<void> _add(Map<String, dynamic> b) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: AdminText(context.l10n.connectorHubsAreNotOnThis),
    ));
  }

  @override
  Widget body(Map<String, dynamic> d) {
    final brokers = jsonList(d['brokers']);
    return AdminSectionCard(
      title: context.l10n.composioAndArcade,
      icon: Icons.extension_rounded,
      subtitle:
          context.l10n.connectorHubsBringHundredsOfApps,
      child: brokers.isEmpty
          ? AdminEmptyState(
              context.l10n.noConnectorHubs,
              context.l10n.presetsFromTheNodeAppearHere,
              icon: Icons.extension_outlined,
            )
          : Column(
              children: [
                for (final b in brokers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassSurface(
                      borderRadius: BorderRadius.circular(AppShape.innerOf(context)),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: ShapeDecoration(
                                color: ThemeRoles.wellFill(context),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Icon(
                                Icons.hub_rounded,
                                color: ThemeRoles.selectedInk(context),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AdminText(
                                    '${b['name']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  AdminText(
                                    '${b['site']}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  AdminText(
                                    '${b['description']}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.35,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                  if ('${b['docs'] ?? ''}'.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    AdminText(
                                      'Docs: ${b['docs']}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              onPressed: () => _add(b),
                              child: AdminText(context.l10n.add2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SsoAdmin extends _Form {
  const _SsoAdmin(super.deps);
  @override
  State<_SsoAdmin> createState() => _SsoAdminState();
}

class _SsoAdminState extends _FormState<_SsoAdmin> {
  @override
  Future<Map<String, dynamic>> fetch() async => jsonMap(
        await widget.deps.service.invokeAction('enterprise', 'providers_list'),
      );

  Future<void> _edit([Map<String, dynamic> p = const {}]) async {
    final body = await showAppDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProviderDialog(p),
    );
    if (body != null) await call('enterprise', 'provider_save', body, 'Saved');
  }

  @override
  Widget body(Map<String, dynamic> d) {
    final providers = jsonList(d['providers']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSectionCard(
          title: context.l10n.singleSignOn,
          icon: Icons.verified_user_rounded,
          subtitle:
              context.l10n.openidConnectProvidersOktaEntraId,
          trailing: FilledButton.tonalIcon(
            onPressed: _edit,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: AdminText(context.l10n.add2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _copyable(
                context,
                context.l10n.redirectUriRegisterItWithThe,
                '${d['redirect_uri'] ?? ''}',
              ),
              if (providers.isEmpty)
                AdminEmptyState(
                  context.l10n.noProvidersYet,
                  context.l10n.addAnOpenidConnectProviderSo,
                  icon: Icons.verified_user_outlined,
                )
              else
                for (final p in providers)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    leading: AdminAvatar(
                      '${p['name'] ?? p['slug'] ?? 'SSO'}',
                      icon: p['enabled'] == true
                          ? Icons.verified_user_rounded
                          : Icons.pause_circle_outline_rounded,
                    ),
                    title: AdminText(
                      '${p['name']} (${p['slug']})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: AdminText(
                      [
                        jsonStrings(p['domains']).join(', '),
                        if (p['required'] == true) 'required',
                        '${p['issuer']}',
                      ].where((x) => x.isNotEmpty).join(' · '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AdminStatusPill(
                          p['enabled'] == true ? 'active' : 'disabled',
                        ),
                        IconButton(
                          tooltip: context.l10n.remove,
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () => call(
                            'enterprise',
                            'provider_delete',
                            {'slug': p['slug']},
                            'Removed',
                          ),
                        ),
                      ],
                    ),
                    onTap: () => _edit(p),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProviderDialog extends StatefulWidget {
  const _ProviderDialog(this.p);
  final Map<String, dynamic> p;
  @override
  State<_ProviderDialog> createState() => _ProviderDialogState();
}

class _ProviderDialogState extends State<_ProviderDialog> {
  late final slug = TextEditingController(text: '${widget.p['slug'] ?? ''}');
  late final name = TextEditingController(text: '${widget.p['name'] ?? ''}');
  late final issuer = TextEditingController(
    text: '${widget.p['issuer'] ?? ''}',
  );
  late final clientId = TextEditingController(
    text: '${widget.p['client_id'] ?? ''}',
  );
  final secret = TextEditingController();
  late final domains = TextEditingController(
    text: jsonStrings(widget.p['domains']).join(', '),
  );
  late final groupsClaim = TextEditingController(
    text: '${widget.p['groups_claim'] ?? 'groups'}',
  );
  late final adminGroups = TextEditingController(
    text: jsonStrings(widget.p['admin_groups']).join(', '),
  );
  late bool required = widget.p['required'] == true;
  late bool enabled = widget.p['enabled'] != false;

  @override
  void dispose() {
    for (final c in [
      slug,
      name,
      issuer,
      clientId,
      secret,
      domains,
      groupsClaim,
      adminGroups,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: AdminText(
          widget.p.isEmpty ? context.l10n.addAProvider : context.l10n.edit2("${widget.p['name']}"),
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(slug, context.l10n.slug, help: context.l10n.shortIdEGOkta),
                _field(name, context.l10n.nameShownOnTheSignIn),
                _field(issuer, context.l10n.issuerUrl, help: context.l10n.eGHttpsAcmeOktaCom),
                _field(clientId, context.l10n.clientId2),
                _field(
                  secret,
                  context.l10n.clientSecret,
                  secret: true,
                  help: widget.p.isEmpty ? null : context.l10n.leaveEmptyToKeepIt,
                ),
                _field(domains, context.l10n.emailDomains, help: context.l10n.commaSeparated),
                _field(groupsClaim, context.l10n.groupsClaim),
                _field(
                  adminGroups,
                  context.l10n.administratorGroups,
                  help: context.l10n.membersBecomeAdministrators,
                ),
                const SizedBox(height: 4),
                AppSwitchCard(
                  title: context.l10n.requiredForTheseDomains,
                  subtitle: context.l10n.peopleOnTheseDomainsCanOnly,
                  value: required,
                  onChanged: (v) => setState(() => required = v),
                ),
                const SizedBox(height: 8),
                AppSwitchCard(
                  title: context.l10n.onLabel,
                  subtitle: context.l10n.offerThisProviderOnTheSign,
                  value: enabled,
                  onChanged: (v) => setState(() => enabled = v),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AdminText(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              if (widget.p['id'] != null) 'id': widget.p['id'],
              'slug': slug.text.trim(),
              'name': name.text.trim(),
              'issuer': issuer.text.trim(),
              'client_id': clientId.text.trim(),
              if (secret.text.isNotEmpty) 'client_secret': secret.text,
              'domains': _list(domains.text),
              'groups_claim': groupsClaim.text.trim(),
              'admin_groups': _list(adminGroups.text),
              'required': required,
              'enabled': enabled,
            }),
            child: AdminText(context.l10n.save),
          ),
        ],
      );
}

class _DirectoryAdmin extends _Form {
  const _DirectoryAdmin(super.deps);
  @override
  State<_DirectoryAdmin> createState() => _DirectoryAdminState();
}

class _DirectoryAdminState extends _FormState<_DirectoryAdmin> {
  final adminGroups = TextEditingController();
  final trustDomain = TextEditingController();
  final bundleUrl = TextEditingController();
  final audience = TextEditingController();
  bool spiffeRequired = false;

  @override
  Future<Map<String, dynamic>> fetch() async {
    final service = widget.deps.service;
    final results = await Future.wait([
      service.invokeAction('enterprise', 'settings_get'),
      service.invokeAction('enterprise', 'organizations_list'),
      service.invokeAction('enterprise', 'directory_list'),
    ]);
    final settings = jsonMap(results[0]);
    final st = jsonMap(settings['settings']);
    adminGroups.text = jsonStrings(st['scim_admin_groups']).join(', ');
    trustDomain.text = '${st['spiffe_trust_domain'] ?? ''}';
    bundleUrl.text = '${st['spiffe_bundle_url'] ?? ''}';
    audience.text = '${st['spiffe_audience'] ?? ''}';
    spiffeRequired = st['spiffe_required'] == true;
    return {
      ...settings,
      'organizations': jsonMap(results[1])['organizations'],
      'people': jsonMap(results[2])['people'],
    };
  }

  @override
  void dispose() {
    for (final c in [adminGroups, trustDomain, bundleUrl, audience]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _newToken() async {
    final out = await call('enterprise', 'scim_token_new', const {});
    if (out == null || !mounted) return;
    await showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: AdminText(context.l10n.scimToken),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _copyable(context, context.l10n.baseUrl, '${out['base_url']}'),
            _copyable(
              context,
              context.l10n.bearerTokenShownOnceTheOld,
              '${out['token']}',
            ),
          ],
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

  Future<void> _org([Map<String, dynamic> o = const {}]) async {
    final name = await askText(
      context,
      context.l10n.organizationName,
      initial: '${o['name'] ?? ''}',
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    final domains = await askText(
      context,
      context.l10n.emailDomainsCommaSeparated,
      initial: jsonStrings(o['domains']).join(', '),
    );
    if (domains == null || !mounted) return;
    await call('enterprise', 'organization_save', {
      if (o['id'] != null) 'id': o['id'],
      'name': name.trim(),
      'domains': _list(domains),
      if (o['space_id'] != null) 'space_id': o['space_id'],
    }, 'Saved');
  }

  @override
  Widget body(Map<String, dynamic> d) {
    final people = jsonList(d['people']);
    final orgs = jsonList(d['organizations']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSectionCard(
          title: context.l10n.directoryScim20,
          icon: Icons.sync_alt_rounded,
          subtitle:
              context.l10n.yourIdentityProviderCreatesUpdatesAnd,
          trailing: OutlinedButton.icon(
            onPressed: _newToken,
            icon: const Icon(Icons.key_rounded, size: 18),
            label: AdminText(context.l10n.newToken),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _copyable(context, context.l10n.baseUrl, '${d['scim_base_url'] ?? ''}'),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AdminStatusPill(
                  d['scim_configured'] == true ? 'active' : context.l10n.needsSetup,
                ),
              ),
              _field(
                adminGroups,
                context.l10n.administratorGroups,
                help: context.l10n.directoryGroupsWhoseMembersAreAdministrators,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: context.l10n.organizations,
          icon: Icons.apartment_rounded,
          subtitle:
              context.l10n.peopleArePlacedInTheirOrganization,
          trailing: TextButton.icon(
            onPressed: _org,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: AdminText(context.l10n.add2),
          ),
          child: orgs.isEmpty
              ? AdminEmptyState(
                  context.l10n.noOrganizations,
                  context.l10n.addOneSoPeopleLandIn,
                  icon: Icons.apartment_outlined,
                )
              : Column(
                  children: [
                    for (final o in orgs)
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 2),
                        leading: AdminAvatar(
                          '${o['name'] ?? 'Org'}',
                          icon: Icons.apartment_rounded,
                        ),
                        title: AdminText(
                          '${o['name']}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: AdminText(jsonStrings(o['domains']).join(', ')),
                        onTap: () => _org(o),
                        trailing: IconButton(
                          tooltip: context.l10n.remove,
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () => call(
                            'enterprise',
                            'organization_delete',
                            {'id': o['id']},
                            'Removed',
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: context.l10n.workloadIdentitySpiffe,
          icon: Icons.fingerprint_rounded,
          subtitle:
              context.l10n.theAgentRuntimeProvesWhoIt,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(trustDomain, context.l10n.trustDomain, help: context.l10n.eGBuddyInternal),
              _field(
                bundleUrl,
                context.l10n.jwksBundleUrl,
                help: context.l10n.eGHttpSpireOidc8008,
              ),
              _field(audience, context.l10n.audience),
              AppSwitchCard(
                icon: Icons.verified_outlined,
                title: context.l10n.requireIt,
                subtitle: spiffeRequired
                    ? context.l10n.callsWithoutAValidSvidAre
                    : context.l10n.optionalForNow,
                value: spiffeRequired,
                onChanged: (v) => setState(() => spiffeRequired = v),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: () => call('enterprise', 'settings_set', {
                    'scim_admin_groups': _list(adminGroups.text),
                    'spiffe_trust_domain': trustDomain.text.trim(),
                    'spiffe_bundle_url': bundleUrl.text.trim(),
                    'spiffe_audience': audience.text.trim(),
                    'spiffe_required': spiffeRequired,
                  }, 'Saved'),
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: AdminText(context.l10n.saveDirectorySettings),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AdminSectionCard(
          title: context.l10n.peopleFromTheDirectory,
          icon: Icons.people_rounded,
          subtitle: context.l10n.provisionedAccounts(people.length),
          child: people.isEmpty
              ? AdminEmptyState(
                  context.l10n.noDirectoryPeopleYet,
                  context.l10n.accountsAppearHereOnceYourIdentity,
                  icon: Icons.person_off_outlined,
                )
              : Column(
                  children: [
                    for (final p in people)
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 2),
                        leading: AdminAvatar(
                          '${p['user_name'] ?? p['email'] ?? 'User'}',
                          icon: p['active'] == true
                              ? Icons.person_rounded
                              : Icons.person_off_outlined,
                        ),
                        title: AdminText(
                          '${p['user_name']}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: AdminText(
                          [
                            p['email'],
                            jsonStrings(p['groups']).join(', '),
                          ].where((x) => '$x'.isNotEmpty).join(' · '),
                        ),
                        trailing: p['active'] == true
                            ? TextButton(
                                onPressed: () async {
                                  final ok = await showAppDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title:
                                          AdminText(context.l10n.offboard("${p['user_name']}")),
                                      content: AdminText(
                                        context.l10n.disablesTheAccountNowEndsIts,
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: AdminText(context.l10n.cancel),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: AdminText(context.l10n.offboard2),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    await call('enterprise', 'deprovision', {
                                      'account': p['id'],
                                    }, 'Offboarded');
                                  }
                                },
                                child: AdminText(context.l10n.offboard2),
                              )
                            : const AdminStatusPill('disabled'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
