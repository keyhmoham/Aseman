import 'dart:async';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../app_dependencies.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/network/messenger_gateway.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/messenger.dart';
import '../../../data/models/space.dart';
import '../../../data/repositories/messenger_repository.dart';
import '../../../shared/widgets/app_inputs.dart';
import '../bridged_summary.dart';
import '../chat/attachments.dart';
import 'people_picker.dart';

/// Reads a picture for a group: from the system dialog; a test gives its own.
typedef AvatarPicker = Future<PickedAttachment?> Function();

Future<PickedAttachment?> pickGroupPicture() async {
  final f = await openFile(acceptedTypeGroups: [
    XTypeGroup(label: appL10n.pictures, extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif'], mimeTypes: ['image/*'], uniformTypeIdentifiers: ['public.image']),
  ]);
  if (f == null) return null;
  final bytes = await f.readAsBytes();
  final mime = (f.mimeType != null && f.mimeType!.startsWith('image/')) ? f.mimeType! : mimeOfName(f.name);
  return PickedAttachment(bytes: bytes, name: f.name, mime: mime);
}

/// Makes a group on one of the person's connected messengers. Returns the new chat as a row of the
/// Chats list, or null when none was made.
Future<ChatSummary?> promptNewGroup(BuildContext context, AppDependencies deps, {AvatarPicker? pickPicture}) async {
  final repo = deps.messengers;
  final api = deps.messengerApi;
  if (repo == null || api == null) return null;
  await repo.refreshPlatforms();
  if (!context.mounted) return null;
  // Only a network whose bridge says it can create a group is offered; asking is cheap (the gateway keeps the answer).
  final offers = <GroupOffer>[];
  await Future.wait([
    for (final p in repo.platforms.where((p) => p.logins.isNotEmpty))
      () async {
        try {
          final t = await api.groupTypes(p.id);
          if (t.canCreate) offers.add(GroupOffer(p, t));
        } catch (_) {}
      }(),
  ]);
  offers.sort((a, b) => a.platform.name.compareTo(b.platform.name));
  if (!context.mounted) return null;
  if (offers.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.noneOfYourConnectedMessengersCan2)));
    return null;
  }
  final chat = await Navigator.of(context).push<BridgedChat>(MaterialPageRoute(
    builder: (_) => NewGroupPage(repo: repo, api: api, offers: offers, pickPicture: pickPicture ?? pickGroupPicture),
  ));
  if (chat == null) return null;
  return summaryOfBridged(chat, imageUrl: api.mediaUrlNow(chat.avatar) ?? '');
}

/// A network that can make groups, with what its bridge says about them.
class GroupOffer {
  const GroupOffer(this.platform, this.types);
  final MessengerPlatform platform;
  final GroupTypes types;
}

/// "24 hours", "7 days": a disappearing-messages timer in words.
String timerLabel(int ms) {
  final h = ms / 3600000;
  if (h < 1) return '${(ms / 60000).round()} minutes';
  if (h < 48) return '${h.round()} hour${h.round() == 1 ? '' : 's'}';
  final d = (h / 24).round();
  return '$d days';
}

class NewGroupPage extends StatefulWidget {
  const NewGroupPage({super.key, required this.repo, required this.api, required this.offers, required this.pickPicture});
  final MessengerRepository repo;
  final MessengerApi api;
  final List<GroupOffer> offers;
  final AvatarPicker pickPicture;

  @override
  State<NewGroupPage> createState() => _NewGroupPageState();
}

class _NewGroupPageState extends State<NewGroupPage> {
  late GroupOffer _offer = widget.offers.first;
  late String _login = _offer.platform.logins.first.id;
  late GroupType _type = _offer.types.types.first;
  final _name = TextEditingController();
  final _topic = TextEditingController();
  final _username = TextEditingController();
  final List<PersonRef> _people = [];
  PickedAttachment? _picture;
  int _disappear = 0;
  bool _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _topic, _username]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _topic.dispose();
    _username.dispose();
    super.dispose();
  }

  void _chooseNetwork(String id) => setState(() {
        _offer = widget.offers.firstWhere((o) => o.platform.id == id);
        _login = _offer.platform.logins.first.id;
        _type = _offer.types.types.first;
        _people.clear();
        _picture = null;
        _disappear = 0;
      });

  /// Why the form cannot be sent yet, in words; empty when it can.
  String get _problem {
    final n = _name.text.trim();
    final nr = _type.name;
    if (nr.required && n.isEmpty) return 'Give the group a name.';
    if (n.isNotEmpty && n.length < nr.minLength) return 'The name needs at least ${nr.minLength} characters.';
    if (nr.maxLength > 0 && n.length > nr.maxLength) return 'The name can have ${nr.maxLength} characters at most.';
    final pr = _type.participants;
    if (_people.length < pr.minLength) return 'Add at least ${pr.minLength} ${pr.minLength == 1 ? 'person' : 'people'}.';
    if (pr.required && _people.isEmpty) return 'Add at least one person.';
    if (pr.maxLength > 0 && _people.length > pr.maxLength) return 'A group here can have ${pr.maxLength} people besides you at most.';
    final tr = _type.topic;
    if (tr.required && _topic.text.trim().isEmpty) return 'This kind of group needs a topic.';
    if (tr.maxLength > 0 && _topic.text.trim().length > tr.maxLength) return 'The topic can have ${tr.maxLength} characters at most.';
    if (_type.username.required && _username.text.trim().isEmpty) return 'This kind of group needs a username.';
    if (_type.avatar.required && _picture == null) return 'This kind of group needs a picture.';
    return '';
  }

  Future<void> _addPeople() async {
    final picked = await showPeoplePicker(context,
        api: widget.api, platform: _offer.platform, login: _login, exclude: {for (final p in _people) p.id}, title: context.l10n.addPeople, action: context.l10n.add2);
    if (picked != null && mounted) setState(() => _people.addAll(picked));
  }

  Future<void> _pickPicture() async {
    final f = await widget.pickPicture();
    if (f == null || !mounted) return;
    if (f.bytes.length > 5 << 20) {
      setState(() => _error = 'That picture is too large (5 MB at most).');
      return;
    }
    setState(() {
      _picture = f;
      _error = '';
    });
  }

  Future<void> _create() async {
    if (_busy || _problem.isNotEmpty) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      var mxc = '';
      if (_picture != null && _type.avatar.allowed) mxc = await widget.api.uploadAvatar(_picture!.bytes, _picture!.mime);
      final made = await widget.api.createGroup(
        platform: _offer.platform.id,
        login: _login,
        type: _type.id,
        name: _name.text.trim(),
        topic: _type.topic.allowed ? _topic.text.trim() : '',
        username: _type.username.allowed ? _username.text.trim() : '',
        avatarMxc: mxc,
        participants: [for (final p in _people) p.id],
        disappearMs: _type.disappear.allowed ? _disappear : 0,
      );
      final chat = await widget.repo.openCreated(made);
      if (!mounted) return;
      if (made.failed.isNotEmpty) {
        final names = {for (final p in _people) p.id: p.label};
        final lines = [for (final e in made.failed.entries) '${names[e.key] ?? e.key}: ${e.value.isEmpty ? 'could not be added' : e.value}'];
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.theGroupWasMadeButNot(lines.join('\n')))));
      }
      if (chat == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.theGroupWasMadeItWill)));
        Navigator.of(context).pop();
        return;
      }
      Navigator.of(context).pop(chat);
    } on GatewayException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final type = _type;
    final problem = _problem;
    final multiNet = widget.offers.length > 1;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.newGroup)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (multiNet) ...[
              AppChoiceField<String>(
                label: context.l10n.messenger,
                value: _offer.platform.id,
                choices: [for (final o in widget.offers) AppChoice(o.platform.id, o.platform.name)],
                onChanged: _chooseNetwork,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_offer.platform.logins.length > 1) ...[
              AppChoiceField<String>(
                label: context.l10n.account,
                value: _login,
                choices: [for (final l in _offer.platform.logins) AppChoice(l.id, l.label)],
                onChanged: (v) => setState(() {
                  _login = v;
                  _people.clear();
                }),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_offer.types.types.length > 1) ...[
              AppChoiceField<String>(
                label: context.l10n.kindOfGroup,
                value: type.id,
                choices: [for (final t in _offer.types.types) AppChoice(t.id, t.description.isEmpty ? t.id : t.description)],
                onChanged: (v) => setState(() => _type = _offer.types.types.firstWhere((t) => t.id == v)),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (type.avatar.allowed) ...[
                _PictureButton(picture: _picture, onTap: _pickPicture, onClear: _picture == null ? null : () => setState(() => _picture = null)),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AppFieldLabel(type.name.required ? context.l10n.name : context.l10n.nameOptional),
                  TextField(key: const ValueKey('group-name'), controller: _name, autofocus: true, textCapitalization: TextCapitalization.sentences, maxLength: type.name.maxLength > 0 ? type.name.maxLength : null),
                ]),
              ),
            ]),
            if (type.topic.allowed) ...[
              const SizedBox(height: AppSpacing.md),
              AppFieldLabel(type.topic.required ? context.l10n.topic : context.l10n.topicOptional),
              TextField(key: const ValueKey('group-topic'), controller: _topic, minLines: 1, maxLines: 3, maxLength: type.topic.maxLength > 0 ? type.topic.maxLength : null),
            ],
            if (type.username.allowed) ...[
              const SizedBox(height: AppSpacing.md),
              AppFieldLabel(type.username.required ? context.l10n.username : context.l10n.usernameOptional),
              TextField(key: const ValueKey('group-username'), controller: _username, maxLength: type.username.maxLength > 0 ? type.username.maxLength : null),
            ],
            if (type.disappear.allowed && type.disappear.timers.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              AppChoiceField<int>(
                label: context.l10n.disappearingMessages,
                value: _disappear,
                choices: [AppChoice(0, context.l10n.off), for (final t in type.disappear.timers) AppChoice(t, timerLabel(t))],
                onChanged: (v) => setState(() => _disappear = v),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(children: [
              Expanded(child: AppFieldLabel(_peopleLabel(type.participants))),
              TextButton.icon(key: const ValueKey('add-people'), onPressed: _addPeople, icon: const Icon(Icons.person_add_alt_1_rounded, size: 18), label: Text(context.l10n.add2)),
            ]),
            if (_people.isEmpty)
              Text(type.participants.allowed ? context.l10n.noOneYet : context.l10n.thisKindOfGroupStartsWith, style: TextStyle(color: scheme.onSurfaceVariant))
            else
              Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                for (final p in _people) InputChip(key: ValueKey('member-${p.id}'), label: Text(p.label), onDeleted: () => setState(() => _people.remove(p))),
              ]),
            const SizedBox(height: AppSpacing.lg),
            if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: Text(_error, key: const ValueKey('group-error'), style: TextStyle(color: scheme.error))),
            if (problem.isNotEmpty && (_name.text.isNotEmpty || _people.isNotEmpty))
              Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: Text(problem, key: const ValueKey('group-problem'), style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13))),
            FilledButton(
              key: const ValueKey('create-group'),
              onPressed: _busy || problem.isNotEmpty ? null : _create,
              child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(context.l10n.createGroupOn(_offer.platform.name)),
            ),
          ],
        ),
      ),
    );
  }

  String _peopleLabel(GroupFieldRule r) {
    final parts = <String>[];
    if (r.minLength > 0) parts.add('at least ${r.minLength}');
    if (r.maxLength > 0) parts.add('up to ${r.maxLength}');
    return parts.isEmpty ? context.l10n.people : context.l10n.people2(parts.join(', '));
  }
}

class _PictureButton extends StatelessWidget {
  const _PictureButton({required this.picture, required this.onTap, this.onClear});
  final PickedAttachment? picture;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: context.l10n.groupPicture,
      child: InkWell(
        key: const ValueKey('group-picture'),
        customBorder: const CircleBorder(),
        onTap: onTap,
        onLongPress: onClear,
        child: CircleAvatar(
          radius: 34,
          backgroundColor: scheme.surfaceContainerHighest,
          foregroundImage: picture == null ? null : MemoryImage(Uint8List.fromList(picture!.bytes)),
          // A file that is not a picture shows the icon, not an error; the server refuses it properly.
          onForegroundImageError: picture == null ? null : (_, __) {},
          child: Icon(Icons.add_a_photo_rounded, color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
