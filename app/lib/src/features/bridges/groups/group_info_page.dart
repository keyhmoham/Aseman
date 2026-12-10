import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/messenger_gateway.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/messenger.dart';
import '../../../data/repositories/messenger_repository.dart';
import '../../../shared/widgets/app_form.dart';
import '../../../shared/widgets/app_inputs.dart';
import '../../../shared/widgets/avatar.dart';
import '../../../shared/widgets/overlay_panels.dart';
import '../../messenger/presentation/chat_page.dart' show ChatAvatar;
import '../bridged_summary.dart';
import '../chat/attachments.dart';
import '../chat/message_bubble.dart' show senderColor;
import 'new_group_page.dart' show AvatarPicker, pickGroupPicture;
import 'people_picker.dart';

/// What the group page returns when the person left the group, so the chat under it closes too.
const leftGroup = 'left';

/// A group: its name, picture and topic, who is in it, and what the person may do about it.
///
/// Nothing is offered that the person cannot do: what they may change is their power in the room
/// (an admin of the group, or anyone where the group lets everyone) and then only what the
/// network's bridge takes from this app. The gateway works that out; this page only draws it.
/// A change goes to the network and the page says what the network answered.
class GroupInfoPage extends StatefulWidget {
  const GroupInfoPage({super.key, required this.repo, required this.api, required this.chatId, required this.platform, this.pickPicture});
  final MessengerRepository repo;
  final MessengerApi api;
  final String chatId;
  final MessengerPlatform? platform;
  final AvatarPicker? pickPicture;

  @override
  State<GroupInfoPage> createState() => _GroupInfoPageState();
}

class _GroupInfoPageState extends State<GroupInfoPage> {
  GroupDetails? _group;
  String _error = '';
  bool _busy = false;

  BridgedChat? get _chat => widget.repo.chat(widget.chatId);
  String get _network => widget.platform?.name ?? context.l10n.theNetwork;

  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_changed);
    unawaited(_load());
  }

  @override
  void dispose() {
    widget.repo.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      final g = await widget.api.group(widget.chatId);
      if (mounted) {
        setState(() {
          _group = g;
          _error = '';
        });
      }
    } on GatewayException catch (e) {
      if (mounted && _group == null) setState(() => _error = e.message);
    }
  }

  void _snack(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Runs a change, then says what the network answered and reads the group again.
  Future<bool> _do(Future<GroupOutcome> Function() change, {String done = ''}) async {
    if (_busy) return false;
    setState(() => _busy = true);
    var ok = false;
    try {
      final o = await change();
      ok = o.ok;
      if (o.pending) {
        _snack(context.l10n.sentHasNotConfirmedItYet(_network));
      } else if (done.isNotEmpty) {
        _snack(done);
      }
    } on GatewayException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    // The bridge puts the room right again if it refused; the page shows how it really is.
    unawaited(widget.repo.refreshChats());
    await _load();
    return ok;
  }

  Future<void> _edit(GroupDetails g) async {
    final r = await showAppForm<_Edit>(context, _EditForm(group: g, pick: widget.pickPicture ?? pickGroupPicture));
    if (r == null || !mounted) return;
    var mxc = '';
    if (r.picture != null) {
      try {
        mxc = await widget.api.uploadAvatar(r.picture!.bytes, r.picture!.mime);
      } on GatewayException catch (e) {
        _snack(e.message);
        return;
      }
    }
    await _do(() => widget.api.editGroup(widget.chatId, name: r.name, topic: r.topic, avatarMxc: mxc), done: context.l10n.saved);
  }

  Future<void> _add(GroupDetails g) async {
    final platform = widget.platform;
    final chat = _chat;
    if (platform == null || chat == null) return;
    final picked = await showPeoplePicker(context,
        api: widget.api, platform: platform, login: chat.loginId, exclude: {for (final m in g.members) m.id}, title: context.l10n.addPeople, action: context.l10n.add2, needMxid: true);
    if (picked == null || picked.isEmpty || !mounted) return;
    var added = 0;
    for (final p in picked) {
      if (!await _do(() => widget.api.addMember(widget.chatId, p.mxid))) break;
      added++;
    }
    if (added > 0) _snack(added == 1 ? context.l10n.added(picked.first.label) : context.l10n.addedPeople(added));
  }

  Future<void> _memberMenu(GroupDetails g, GroupMember m) async {
    final choice = await showAppSheet<String>(
      context,
      SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.xs), child: Align(alignment: AlignmentDirectional.centerStart, child: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)))),
          if (m.canSetRole)
            ListTile(
              key: const ValueKey('member-role'),
              leading: Icon(m.admin ? Icons.remove_moderator_outlined : Icons.admin_panel_settings_outlined),
              title: Text(m.admin ? context.l10n.removeAsAdmin : context.l10n.makeAdmin),
              onTap: () => Navigator.pop(context, 'role'),
            ),
          if (m.canRemove)
            ListTile(
              key: const ValueKey('member-remove'),
              leading: Icon(Icons.person_remove_outlined, color: Theme.of(context).colorScheme.error),
              title: Text(m.pending ? context.l10n.cancelInvitation : context.l10n.removeFromGroup, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
        ]),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'role') {
      await _do(() => widget.api.setRole(widget.chatId, m.id, admin: !m.admin), done: m.admin ? context.l10n.isNoLongerAnAdmin(m.name) : context.l10n.isAnAdminNow(m.name));
    } else if (choice == 'remove') {
      final ok = await confirmAppAction(context,
          icon: Icons.person_remove_outlined, title: context.l10n.remove3(m.name), message: context.l10n.theyWillBeTakenOutOf(_network), action: context.l10n.remove, destructive: false);
      if (ok && mounted) await _do(() => widget.api.removeMember(widget.chatId, m.id), done: context.l10n.wasRemoved(m.name));
    }
  }

  Future<void> _leave(GroupDetails g) async {
    final ok = await confirmAppAction(context,
        icon: Icons.logout_rounded, title: context.l10n.leave2(g.name), message: context.l10n.youWillLeaveTheGroupOn(_network), action: context.l10n.leave, destructive: false);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final o = await widget.repo.leaveGroup(widget.chatId);
      if (!mounted) return;
      if (o.pending) {
        _snack(context.l10n.sentHasNotConfirmedThatYou(_network));
        setState(() => _busy = false);
        return;
      }
      // $_network is told by its bridge; it does not report back to a group the person has left.
      _snack(context.l10n.youLeft(g.name));
      Navigator.of(context).pop(leftGroup);
    } on GatewayException catch (e) {
      _snack(e.message);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = _group;
    final chat = _chat;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.groupInfo)),
      body: SafeArea(
        child: g == null
            ? Center(
                child: _error.isEmpty
                    ? const CircularProgressIndicator()
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_error, textAlign: TextAlign.center),
                        TextButton(onPressed: _load, child: Text(context.l10n.tryAgain)),
                      ]),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.only(bottom: AppSpacing.xl), children: [
                  _header(context, g, chat),
                  if (g.can.invite) ListTile(key: const ValueKey('add-members'), leading: const CircleAvatar(child: Icon(Icons.person_add_alt_1_rounded)), title: Text(context.l10n.addPeople), onTap: _busy ? null : () => _add(g)),
                  for (final m in g.members) _memberTile(context, g, m),
                  if (g.can.leave) ...[
                    const Divider(),
                    ListTile(
                      key: const ValueKey('leave-group'),
                      leading: Icon(Icons.logout_rounded, color: Theme.of(context).colorScheme.error),
                      title: Text(context.l10n.leaveGroup, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      onTap: _busy ? null : () => _leave(g),
                    ),
                  ],
                ]),
              ),
      ),
    );
  }

  Widget _header(BuildContext context, GroupDetails g, BridgedChat? chat) {
    final scheme = Theme.of(context).colorScheme;
    final joined = g.members.where((m) => !m.pending).length;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(children: [
        if (chat != null) ChatAvatar(chat: summaryOfBridged(chat, imageUrl: widget.api.mediaUrlNow(g.avatar) ?? widget.api.mediaUrlNow(chat.avatar) ?? ''), radius: 44),
        const SizedBox(height: AppSpacing.sm),
        Text(g.name, key: const ValueKey('group-title'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text('$joined ${joined == 1 ? 'member' : 'members'} · $_network', style: TextStyle(color: scheme.onSurfaceVariant)),
        if (g.topic.isNotEmpty) Padding(padding: const EdgeInsets.only(top: AppSpacing.sm), child: Text(g.topic, key: const ValueKey('group-topic-text'), textAlign: TextAlign.center)),
        if (g.can.edit)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: OutlinedButton.icon(key: const ValueKey('edit-group'), onPressed: _busy ? null : () => _edit(g), icon: const Icon(Icons.edit_rounded, size: 18), label: Text(context.l10n.edit)),
          ),
      ]),
    );
  }

  Widget _memberTile(BuildContext context, GroupDetails g, GroupMember m) {
    final scheme = Theme.of(context).colorScheme;
    final url = m.avatar.isEmpty ? null : widget.api.mediaUrlNow(m.avatar);
    final actions = m.canRemove || m.canSetRole;
    return ListTile(
      key: ValueKey('member-${m.id}'),
      leading: AppAvatar(m.name.isEmpty ? '?' : String.fromCharCode(m.name.runes.first).toUpperCase(), color: senderColor(scheme, m.id), radius: 20, image: url == null ? null : NetworkImage(url)),
      title: Text(m.me ? '${m.name} (you)' : m.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: m.pending ? Text(context.l10n.invited) : null,
      trailing: m.admin
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(999)),
              child: Text(context.l10n.admin, style: TextStyle(color: scheme.onPrimaryContainer, fontSize: 11.5, fontWeight: FontWeight.w700)),
            )
          : null,
      onTap: actions && !_busy ? () => _memberMenu(g, m) : null,
      onLongPress: actions && !_busy ? () => _memberMenu(g, m) : null,
    );
  }
}

class _Edit {
  const _Edit({this.name, this.topic, this.picture});
  final String? name;
  final String? topic;
  final PickedAttachment? picture;
}

/// Edits what the person may edit: a field they may not change is not on the form.
class _EditForm extends StatefulWidget {
  const _EditForm({required this.group, required this.pick});
  final GroupDetails group;
  final AvatarPicker pick;
  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends State<_EditForm> {
  late final _name = TextEditingController(text: widget.group.name);
  late final _topic = TextEditingController(text: widget.group.topic);
  PickedAttachment? _picture;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    _topic.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _topic.dispose();
    super.dispose();
  }

  bool get _nameChanged => widget.group.can.rename && _name.text.trim() != widget.group.name;
  bool get _topicChanged => widget.group.can.topic && _topic.text.trim() != widget.group.topic;
  bool get _valid => (!widget.group.can.rename || _name.text.trim().isNotEmpty) && (_nameChanged || _topicChanged || _picture != null);

  @override
  Widget build(BuildContext context) {
    final can = widget.group.can;
    return AppFormFrame(
      icon: Icons.edit_rounded,
      title: context.l10n.editGroup,
      submit: context.l10n.save,
      onSubmit: _valid
          ? () => Navigator.pop(context, _Edit(name: _nameChanged ? _name.text.trim() : null, topic: _topicChanged ? _topic.text.trim() : null, picture: _picture))
          : null,
      children: [
        if (can.avatar)
          Row(children: [
            InkWell(
              key: const ValueKey('edit-picture'),
              customBorder: const CircleBorder(),
              onTap: () async {
                final f = await widget.pick();
                if (f != null && mounted) setState(() => _picture = f);
              },
              child: CircleAvatar(radius: 30, foregroundImage: _picture == null ? null : MemoryImage(_picture!.bytes), onForegroundImageError: _picture == null ? null : (_, __) {}, child: const Icon(Icons.add_a_photo_rounded)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(_picture == null ? context.l10n.changePicture : context.l10n.newPictureChosen),
          ]),
        if (can.rename) Column(crossAxisAlignment: CrossAxisAlignment.start, children: [AppFieldLabel(context.l10n.name), TextField(key: const ValueKey('edit-name'), controller: _name, textCapitalization: TextCapitalization.sentences)]),
        if (can.topic) Column(crossAxisAlignment: CrossAxisAlignment.start, children: [AppFieldLabel(context.l10n.topic), TextField(key: const ValueKey('edit-topic'), controller: _topic, minLines: 1, maxLines: 4)]),
      ],
    );
  }
}
