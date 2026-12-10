import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/messenger_gateway.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/messenger.dart';
import '../../../shared/widgets/app_form.dart';
import '../../../shared/widgets/avatar.dart';
import '../chat/message_bubble.dart' show senderColor;

/// Who a person adds to a group: people of one network, found through that network's bridge.
/// A person is found by typing who they are (a phone number, a username: what the network
/// uses) or picked from the network's own contacts where the bridge offers them.
///
/// Returns the people picked, or null when the sheet was closed.
Future<List<PersonRef>?> showPeoplePicker(
  BuildContext context, {
  required MessengerApi api,
  required MessengerPlatform platform,
  required String login,
  Set<String> exclude = const {},
  String title = 'Add people',
  String action = 'Add',
  bool needMxid = false,
}) =>
    showAppForm<List<PersonRef>>(context, PeoplePicker(api: api, platform: platform, login: login, exclude: exclude, title: title, action: action, needMxid: needMxid));

class PeoplePicker extends StatefulWidget {
  const PeoplePicker({
    super.key,
    required this.api,
    required this.platform,
    required this.login,
    this.exclude = const {},
    this.title = 'Add people',
    this.action = 'Add',
    this.needMxid = false,
  });
  final MessengerApi api;
  final MessengerPlatform platform;
  final String login;

  /// People already in: their ids are not offered.
  final Set<String> exclude;
  final String title;
  final String action;

  /// Adding to an existing group needs the person's Matrix user; creating one needs only their id.
  final bool needMxid;

  @override
  State<PeoplePicker> createState() => _PeoplePickerState();
}

class _PeoplePickerState extends State<PeoplePicker> {
  final _query = TextEditingController();
  final Map<String, PersonRef> _picked = {};
  List<PersonRef> _contacts = const [];
  List<PersonRef> _found = const [];
  bool _loading = true;
  bool _finding = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    unawaited(_loadContacts());
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    try {
      final list = await widget.api.contacts(widget.platform.id, widget.login);
      if (mounted) setState(() => _contacts = list);
    } catch (_) {
      // Not every bridge has a contact list; people are then found by what they are called.
    }
    if (mounted) setState(() => _loading = false);
  }

  bool _offered(PersonRef p) => !widget.exclude.contains(p.id) && !widget.exclude.contains(p.mxid) && (!widget.needMxid || p.mxid.isNotEmpty);

  Future<void> _find() async {
    final q = _query.text.trim();
    if (q.isEmpty || _finding) return;
    setState(() {
      _finding = true;
      _error = '';
      _found = const [];
    });
    List<PersonRef> out = const [];
    try {
      out = await widget.api.searchPeople(widget.platform.id, widget.login, q);
    } catch (_) {
      // A network with no search: the person is looked up by exactly what was typed.
    }
    if (out.isEmpty) {
      try {
        out = [await widget.api.resolvePerson(widget.platform.id, widget.login, q)];
      } on GatewayException catch (e) {
        _error = e.code == 'M_NOT_FOUND' || e.status == 404 ? context.l10n.noOneOnIsCalledThat(widget.platform.name) : e.message;
      }
    }
    if (!mounted) return;
    setState(() {
      _found = out.where(_offered).toList();
      if (out.isNotEmpty && _found.isEmpty) _error = context.l10n.theyAreAlreadyInOrCannot;
      _finding = false;
    });
  }

  void _toggle(PersonRef p) => setState(() => _picked.containsKey(p.id) ? _picked.remove(p.id) : _picked[p.id] = p);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final q = _query.text.trim().toLowerCase();
    final shownContacts = [for (final c in _contacts) if (_offered(c) && (q.isEmpty || c.label.toLowerCase().contains(q) || c.identifiers.any((i) => i.toLowerCase().contains(q)))) c];
    final hint = widget.platform.startChat.hint;
    return AppFormFrame(
      icon: Icons.group_add_rounded,
      title: context.l10n.data(widget.title),
      subtitle: context.l10n.peopleOn(widget.platform.name),
      submit: _picked.isEmpty ? context.l10n.data(widget.action) : '${context.l10n.data(widget.action)} ${_picked.length}',
      onSubmit: _picked.isEmpty ? null : () => Navigator.pop(context, _picked.values.toList()),
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: TextField(
                key: const ValueKey('people-query'),
                controller: _query,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _find(),
                decoration: InputDecoration(hintText: hint.isEmpty ? context.l10n.namePhoneNumberOrUsername : hint, prefixIcon: const Icon(Icons.search_rounded)),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            FilledButton.tonal(key: const ValueKey('people-find'), onPressed: q.isEmpty || _finding ? null : _find, child: _finding ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(context.l10n.find)),
          ]),
          if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: AppSpacing.xs), child: Text(_error, key: const ValueKey('people-error'), style: TextStyle(color: scheme.error, fontSize: 13))),
        ]),
        if (_picked.isNotEmpty)
          Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
            for (final p in _picked.values) InputChip(key: ValueKey('picked-${p.id}'), label: Text(p.label), onDeleted: () => _toggle(p)),
          ]),
        if (_found.isNotEmpty) _section(context, context.l10n.found, _found),
        if (_loading) const Center(child: Padding(padding: EdgeInsets.all(AppSpacing.sm), child: CircularProgressIndicator(strokeWidth: 2))),
        if (shownContacts.isNotEmpty) _section(context, context.l10n.contacts, shownContacts.take(60).toList()),
        if (!_loading && _contacts.isEmpty && _found.isEmpty && _error.isEmpty)
          Text(context.l10n.typeWhoToAddAndPress, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
      ],
    );
  }

  Widget _section(BuildContext context, String title, List<PersonRef> people) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(title, style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700, fontSize: 12.5))),
      for (final p in people)
        CheckboxListTile(
          key: ValueKey('person-${p.id}'),
          contentPadding: EdgeInsets.zero,
          value: _picked.containsKey(p.id),
          onChanged: (_) => _toggle(p),
          controlAffinity: ListTileControlAffinity.trailing,
          secondary: AppAvatar(p.label.isEmpty ? '?' : String.fromCharCode(p.label.runes.first).toUpperCase(), color: senderColor(scheme, p.id), radius: 18, image: p.avatar.isEmpty ? null : _image(p.avatar)),
          title: Text(p.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: p.identifiers.isEmpty ? null : Text(p.identifiers.first, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
    ]);
  }

  ImageProvider? _image(String rel) {
    final url = widget.api.mediaUrlNow(rel);
    return url == null ? null : NetworkImage(url);
  }
}
