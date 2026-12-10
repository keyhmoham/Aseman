import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app_dependencies.dart';
import '../../../core/formatting/billing_units.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shape.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/theme_roles.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../data/models/profile.dart';
import '../../../data/models/space.dart';
import '../../../shared/widgets/app_form.dart';
import '../../../shared/widgets/avatar.dart';
import '../../../shared/widgets/avatar_editor.dart';
import '../../../shared/widgets/backend_action_ui.dart';
import '../../../shared/widgets/glass_surface.dart';
import '../../../shared/widgets/mini_tag.dart';
import '../../../shared/widgets/overlay_panels.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../assistant/assistant.dart';
import '../../rooms/presentation/widgets/new_room_dialog.dart';

/// The one settings panel of a workspace (space): profile & visibility,
/// stats, rooms, members & invites, usage & budget, and — as the very last
/// section — a danger zone to leave (non-owner) or delete (owner) the space.
/// The space's computer, memory and previews are tabs of its left panel.
class SpaceSettingsPanel extends StatefulWidget {
  const SpaceSettingsPanel({
    super.key,
    required this.dependencies,
    required this.space,
    this.onExit,
    this.onUpdated,
  });

  final AppDependencies dependencies;
  final Workspace space;

  /// Invoked after the space was left or deleted, so the caller can close the
  /// panel and switch away.
  final VoidCallback? onExit;

  /// Invoked after the space profile (name/description/visibility) changed.
  final ValueChanged<Workspace>? onUpdated;

  @override
  State<SpaceSettingsPanel> createState() => _SpaceSettingsPanelState();
}

class _SpaceSettingsPanelState extends State<SpaceSettingsPanel> {
  late Workspace _space = widget.space;
  SpaceProfile? _profile;
  List<Map<String, dynamic>> _members = const [];
  List<WorkspaceRoom> _rooms = const [];
  Map<String, dynamic> _usage = const {};

  /// The space's tools that each person connects with their own account,
  /// and whether the caller has connected theirs here.
  late final TextEditingController _name =
      TextEditingController(text: _space.name);
  late final TextEditingController _desc =
      TextEditingController(text: _space.description);
  late bool _public = _space.public;
  bool _loading = true;
  bool _busy = false;
  bool _dirty = false;

  String get _me =>
      widget.dependencies.sessionController.session?.accountId ?? '';

  bool get _isOwner =>
      _space.ownerId == _me || _space.role == 'owner' || _myRole == 'owner';

  /// Owners and admins may manage rooms, members and roles.
  bool get _canManage =>
      _isOwner || _space.role == 'admin' || _myRole == 'admin';

  @override
  void initState() {
    super.initState();
    _name.addListener(_markDirty);
    _desc.addListener(_markDirty);
    _load();
  }

  @override
  void dispose() {
    _name.removeListener(_markDirty);
    _desc.removeListener(_markDirty);
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!mounted) return;
    setState(() => _dirty = _name.text.trim() != _space.name ||
        _desc.text.trim() != _space.description ||
        _public != _space.public);
  }

  void _setPublic(bool value) {
    setState(() => _public = value);
    _markDirty();
  }

  Future<void> _load() async {
    final deps = widget.dependencies;
    setState(() => _loading = true);
    try {
      final results = await Future.wait<Object>([
        deps.service.fetchSpaceProfile(_space.id),
        deps.service.fetchSpaceMembers(_space.id),
        deps.service.fetchRoomsForSpace(_space.id),
      ]);
      if (!mounted) return;
      final profile = results[0] as SpaceProfile;
      final members = results[1] as List<Map<String, dynamic>>;
      final rooms = results[2] as List<WorkspaceRoom>;
      final fresh = Workspace(
        id: _space.id,
        ownerId: profile.ownerId.isEmpty ? _space.ownerId : profile.ownerId,
        name: profile.name.isEmpty ? _space.name : profile.name,
        description: profile.description,
        public: profile.public,
        home: profile.home,
        role: _space.role,
        avatar: profile.avatar,
      );
      setState(() {
        _profile = profile;
        _members = members;
        _rooms = rooms;
        _space = fresh;
        _public = fresh.public;
        _name.text = fresh.name;
        _desc.text = fresh.description;
        _loading = false;
      });
      unawaited(_loadUsage());
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      context.showMessage(context.l10n.couldNotLoadWorkspaceSettings);
    }
  }

  /// Loads the LLM token usage rollup (best-effort: a failure never blocks the
  /// rest of the panel).
  Future<void> _loadUsage() async {
    try {
      final usage =
          await widget.dependencies.service.fetchUsageSummary(_space.id);
      if (!mounted) return;
      setState(() => _usage = usage);
    } catch (_) {}
  }

  /// Sets the most credits the space may spend.
  Future<void> _setBudget() async {
    final body = await showBackendActionForm(context,
        namespace: 'finance',
        action: 'budget_set',
        initialBody: {'space': _space.id, 'cap': 0});
    if (body == null || !mounted) return;
    try {
      await widget.dependencies.service
          .invokeAction('finance', 'budget_set', body: body);
      if (mounted) context.showMessage(context.l10n.budgetSaved2);
    } catch (e) {
      if (mounted) context.showMessage(context.l10n.budgetFailed(e));
    }
  }

  String get _myRole {
    for (final m in _members) {
      if (m['member_id'] == _me) return m['role'] as String? ?? '';
    }
    return _space.role;
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      context.showMessage(context.l10n.workspaceNameCannotBeEmpty);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.dependencies.service.updateSpace(
        _space.id,
        name: name == _space.name ? null : name,
        description: _desc.text.trim(),
        public: _public == _space.public ? null : _public,
      );
      if (!mounted) return;
      setState(() {
        _space = Workspace(
          id: _space.id,
          ownerId: _space.ownerId,
          name: name,
          description: _desc.text.trim(),
          public: _public,
          home: _space.home,
          role: _space.role,
          avatar: _space.avatar,
        );
        _dirty = false;
        _busy = false;
      });
      widget.onUpdated?.call(_space);
      context.showMessage(context.l10n.workspaceSettingsSaved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showMessage(context.l10n.saveFailed(e));
    }
  }

  // ── rooms ────────────────────────────────────────────────────────────────

  Future<void> _createRoom() async {
    final room = await showAppDialog<NewRoom>(
      context: context,
      builder: (_) => const NewRoomDialog(),
    );
    if (room == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.dependencies.service.createRoom(_space.id, room.name, '',
          purpose: room.purpose, icon: room.icon, color: room.color);
      final rooms =
          await widget.dependencies.service.fetchRoomsForSpace(_space.id);
      if (!mounted) return;
      setState(() {
        _rooms = rooms;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showMessage(context.l10n.createRoomFailed(e));
    }
  }

  Future<void> _deleteRoom(WorkspaceRoom room) async {
    final ok = await _confirm(
      title: context.l10n.delete5(room.name),
      message: context.l10n.thisDeletesTheRoomAndIts,
      confirmLabel: context.l10n.deleteRoom,
      destructive: true,
    );
    if (ok != true || !mounted) return;
    try {
      await widget.dependencies.service.deleteRoom(room.id);
      if (!mounted) return;
      setState(() => _rooms = _rooms.where((r) => r.id != room.id).toList());
      context.showMessage(context.l10n.roomDeleted);
    } catch (e) {
      if (!mounted) return;
      context.showMessage(context.l10n.deleteFailed(e));
    }
  }

  // ── members ──────────────────────────────────────────────────────────────

  Future<void> _invite() async {
    final invitee = await showAppDialog<AccountInvite>(
      context: context,
      builder: (_) => _InviteDialog(dependencies: widget.dependencies),
    );
    if (invitee == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.dependencies.service
          .inviteToSpace(_space.id, invitee.id, role: invitee.role);
      final members =
          await widget.dependencies.service.fetchSpaceMembers(_space.id);
      if (!mounted) return;
      setState(() {
        _members = members;
        _busy = false;
      });
      context.showMessage(context.l10n.invitedTo(invitee.handle, _space.name));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showMessage(context.l10n.inviteFailed(e));
    }
  }

  Future<void> _setRole(Map<String, dynamic> member, String role) async {
    try {
      await widget.dependencies.service
          .setMemberRole(_space.id, member['member_id'] as String, role);
      if (!mounted) return;
      setState(() {
        _members = [
          for (final m in _members)
            if (m['member_id'] == member['member_id'])
              {...m, 'role': role}
            else
              m,
        ];
      });
      context.showMessage(context.l10n.roleUpdated);
    } catch (e) {
      if (!mounted) return;
      context.showMessage(context.l10n.roleUpdateFailed(e));
    }
  }

  Future<void> _removeMember(Map<String, dynamic> member) async {
    final handle = member['handle'] as String? ?? context.l10n.thisMember;
    final ok = await _confirm(
      title: context.l10n.remove4(handle),
      message: context.l10n.theyWillLoseAccessToAnd(_space.name),
      confirmLabel: context.l10n.removeMember,
      destructive: true,
    );
    if (ok != true || !mounted) return;
    try {
      await widget.dependencies.service
          .removeSpaceMember(_space.id, member['member_id'] as String);
      if (!mounted) return;
      setState(() => _members = _members
          .where((m) => m['member_id'] != member['member_id'])
          .toList());
      context.showMessage(context.l10n.removed(handle));
    } catch (e) {
      if (!mounted) return;
      context.showMessage(context.l10n.removeFailed(e));
    }
  }

  // ── danger zone (last) ───────────────────────────────────────────────────

  Future<void> _leave() async {
    final ok = await _confirm(
      title: context.l10n.leave2(_space.name),
      message:
          context.l10n.youWillLoseAccessToThis,
      confirmLabel: context.l10n.leaveWorkspace,
      destructive: true,
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.dependencies.service.leaveSpace(_space.id);
      if (!mounted) return;
      setState(() => _busy = false);
      context.showMessage(context.l10n.youLeft(_space.name));
      widget.onExit?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showMessage(context.l10n.leaveFailed(e));
    }
  }

  Future<void> _delete() async {
    final ok = await _confirm(
      title: context.l10n.delete(_space.name),
      message:
          context.l10n.thisPermanentlyDeletesTheWorkspaceIts,
      confirmLabel: context.l10n.deleteWorkspace,
      destructive: true,
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.dependencies.service.deleteSpace(_space.id);
      if (!mounted) return;
      setState(() => _busy = false);
      context.showMessage(context.l10n.wasDeleted(_space.name));
      widget.onExit?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showMessage(context.l10n.deleteFailed(e));
    }
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    required bool destructive,
  }) =>
      confirmAppAction(context,
          icon: destructive
              ? Icons.warning_amber_rounded
              : Icons.help_outline_rounded,
          title: title,
          message: message,
          action: confirmLabel,
          destructive: destructive);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
        child: Column(children: [
      Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 18, 12, 12),
          child: Row(children: [
            AppAvatar(_space.initials,
                color: colors.primary,
                image: widget.dependencies.service.avatarImage(_space.avatar)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(context.l10n.workspaceSettings,
                      style: const TextStyle(
                          fontSize: 24,
                          letterSpacing: -.4,
                          fontWeight: FontWeight.w800)),
                  Text(_space.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11, color: colors.onSurfaceVariant)),
                ])),
            if (_busy)
              const Padding(
                  padding: EdgeInsetsDirectional.only(end: 8),
                  child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))),
            IconButton.filledTonal(
                tooltip: context.l10n.close,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded)),
          ])),
      Expanded(
          child: _loading
              ? const SkeletonPage(
                  padding: EdgeInsets.fromLTRB(24, 20, 24, 28), stats: false)
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _overviewCard(context),
                        const SizedBox(height: 16),
                        _statsCard(context),
                        const SizedBox(height: 16),
                        _roomsCard(context),
                        const SizedBox(height: 16),
                        _membersCard(context),
                        const SizedBox(height: 16),
                        _usageCard(context),
                        const SizedBox(height: 16),
                        _dangerZoneCard(context),
                      ]))),
    ]));
  }

  /// Sets or clears the workspace's picture (its owner and admins may).
  Future<void> _setAvatar(String fileId) async {
    await widget.dependencies.service.setSpaceAvatar(_space.id, fileId);
    if (!mounted) return;
    setState(() => _space = _space.withAvatar(fileId));
    widget.onUpdated?.call(_space);
  }

  // ── overview ─────────────────────────────────────────────────────────────

  Widget _overviewCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _Section(
      title: context.l10n.overview,
      icon: Icons.info_outline_rounded,
      trailing: _dirty
          ? FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(context.l10n.saveChanges))
          : null,
      child: Column(children: [
        Row(children: [
          AvatarEditor(
            service: widget.dependencies.service,
            avatar: _space.avatar,
            initials: _space.initials,
            subject: context.l10n.workspacePicture,
            enabled: _canManage,
            onChanged: _setAvatar,
          ),
          const SizedBox(width: 16),
          Expanded(
              child: TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: context.l10n.workspaceName,
              prefixIcon: const Icon(Icons.badge_outlined),
            ),
          )),
        ]),
        const SizedBox(height: 14),
        TextField(
          controller: _desc,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: context.l10n.description,
            prefixIcon: const Icon(Icons.notes_rounded),
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 14),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.smart_toy_outlined),
          title: Text(context.l10n.agents),
          subtitle: Text(
              context.l10n.responsibilitiesDemonstrationsTheComputerIts),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openPanel(
              context,
              ProjectAgentsPanel(
                  dependencies: widget.dependencies,
                  space: _space.id,
                  title: _space.name)),
        ),
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.publicWorkspace),
          subtitle: Text(
              context.l10n.anyoneCanDiscoverAndJoinPrivate),
          value: _public,
          onChanged: _isOwner ? _setPublic : null,
        ),
        if (!_isOwner)
          Text(
            context.l10n.onlyTheWorkspaceOwnerCanChange,
            style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
          ),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          MiniTag(
              _public ? 'PUBLIC' : 'PRIVATE',
              _public
                  ? AppColors.successOf(context)
                  : Theme.of(context).colorScheme.onSurfaceVariant),
          if (_space.home) MiniTag('HOME', AppColors.primaryOf(context)),
          MiniTag(
              context.l10n.owner2(_profile?.ownerHandle ?? ''),
              _isOwner
                  ? AppColors.cyanOf(context)
                  : Theme.of(context).colorScheme.onSurfaceVariant),
          if (_myRole.isNotEmpty)
            MiniTag(context.l10n.yourRole(context.l10n.dataLoose(_myRole)), AppColors.warningOf(context)),
        ]),
      ]),
    );
  }

  // ── stats ────────────────────────────────────────────────────────────────

  Widget _statsCard(BuildContext context) {
    final p = _profile;
    return _Section(
      title: context.l10n.atAGlance,
      icon: Icons.insights_rounded,
      child: p == null
          ? const Row(children: [
              Expanded(child: SkeletonBox(height: 64)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(height: 64)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(height: 64)),
            ])
          : Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _StatTile(
                    icon: Icons.group_outlined,
                    label: context.l10n.members,
                    value: p.memberCount),
                _StatTile(
                    icon: Icons.forum_outlined,
                    label: context.l10n.rooms,
                    value: p.roomCount),
                _StatTile(
                    icon: Icons.smart_toy_outlined,
                    label: context.l10n.agents,
                    value: p.agentCount),
                _StatTile(
                    icon: Icons.dynamic_feed_outlined,
                    label: context.l10n.posts,
                    value: p.postCount),
                _StatTile(
                    icon: Icons.folder_outlined,
                    label: context.l10n.files,
                    value: p.fileCount),
              ],
            ),
    );
  }

  // ── rooms ────────────────────────────────────────────────────────────────

  Widget _roomsCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _Section(
      title: context.l10n.rooms,
      icon: Icons.forum_outlined,
      trailing: _canManage
          ? IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              tooltip: context.l10n.newRoom,
              onPressed: _busy ? null : _createRoom,
              icon: const Icon(Icons.add_rounded, size: 19))
          : null,
      child: _rooms.isEmpty
          ? Text(context.l10n.noRoomsYet,
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant))
          : Column(children: [
              for (final room in _rooms)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.circle_outlined,
                      size: 20, color: colors.onSurfaceVariant),
                  title: Text(room.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: room.topic.isEmpty ? null : Text(room.topic),
                  trailing: _canManage
                      ? IconButton(
                          tooltip: context.l10n.deleteRoom,
                          visualDensity: VisualDensity.compact,
                          onPressed: _busy ? null : () => _deleteRoom(room),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18),
                          color: AppColors.dangerOf(context))
                      : null,
                ),
            ]),
    );
  }

  // ── members ──────────────────────────────────────────────────────────────

  Widget _membersCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final humanMembers = _members.where((m) => m['kind'] != 'bot').toList();
    return _Section(
      title: context.l10n.members,
      icon: Icons.people_outline_rounded,
      trailing: IconButton.filledTonal(
        visualDensity: VisualDensity.compact,
        tooltip: context.l10n.inviteMember,
        onPressed: _busy ? null : _invite,
        icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
      ),
      child: humanMembers.isEmpty
          ? Text(context.l10n.noMembersYetInviteSomeoneTo,
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant))
          : Column(children: [
              for (final m in humanMembers)
                _MemberTile(
                  member: m,
                  isMe: m['member_id'] == _me,
                  isOwner: (m['role'] as String? ?? '') == 'owner',
                  canManage: _canManage,
                  onRole: (role) => _setRole(m, role),
                  onRemove: () => _removeMember(m),
                ),
            ]),
    );
  }

  // ── LLM token usage (per room / per agent) ───────────────────────────────

  Widget _usageCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rooms = _usage['rooms'] as List? ?? const [];
    final agents = _usage['agents'] as List? ?? const [];
    final totalIn = (_usage['total_in'] as num?)?.toInt() ?? 0;
    final totalOut = (_usage['total_out'] as num?)?.toInt() ?? 0;
    final totalCost = (_usage['total_cost'] as num?)?.toInt() ?? 0;
    return _Section(
      title: context.l10n.llmUsage,
      icon: Icons.bolt_rounded,
      trailing: _canManage
          ? TextButton.icon(
              onPressed: _busy ? null : _setBudget,
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: Text(context.l10n.setBudget))
          : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (totalIn > 0 || totalOut > 0)
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                totalCost > 0
                    ? context.l10n.tokensInOutCost('$totalIn', '$totalOut', formatLedgerCredits(totalCost, exact: true))
                    : context.l10n.tokensInOut('$totalIn', '$totalOut'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              )),
        if (rooms.isEmpty)
          Text(context.l10n.noTokenUsageYet,
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant))
        else ...[
          _usageBreakdown(context.l10n.perRoomChat, rooms),
          const SizedBox(height: 14),
          _usageBreakdown(context.l10n.perAgent, agents),
        ],
      ]),
    );
  }

  Widget _usageBreakdown(String label, List<dynamic> rows) {
    final colors = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      for (final row in rows)
        if (row is Map)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Expanded(
                    child: Text(_usageLabel(row),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12))),
                Text(
                  context.l10n.inOut2(_usageTokens(row, true), _usageTokens(row, false)),
                  style:
                      TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
                ),
                const SizedBox(width: 8),
                Text('${row['requests'] ?? 0}×',
                    style: TextStyle(
                        fontSize: 10, color: colors.onSurfaceVariant)),
              ])),
    ]);
  }

  String _usageLabel(Map<dynamic, dynamic> row) {
    final label = row['label'] as String? ?? '';
    final key = row['key'] as String? ?? '';
    if (label.isNotEmpty && label != '_') return label;
    return key == '_' ? context.l10n.workspace : context.l10n.room2;
  }

  int _usageTokens(Map<dynamic, dynamic> row, bool isIn) {
    final v = isIn ? row['tokens_in'] : row['tokens_out'];
    return (v as num?)?.toInt() ?? 0;
  }

  // ── danger zone (must stay the last section) ─────────────────────────────

  Widget _dangerZoneCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.dangerOf(context).withValues(alpha: .06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.dangerOf(context).withValues(alpha: .35)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.warning_amber_rounded,
              color: AppColors.dangerOf(context), size: 20),
          const SizedBox(width: 10),
          Text(context.l10n.dangerZone,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 12),
        if (_isOwner) ...[
          Text(
            context.l10n.deleteThisWorkspaceForeverAllRooms,
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.dangerOf(context),
                    foregroundColor: Colors.white),
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_forever_rounded, size: 18),
                label: Text(context.l10n.deleteWorkspace),
              )),
        ] else ...[
          Text(
            context.l10n.leaveThisWorkspaceYouWillLose,
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.dangerOf(context),
                    foregroundColor: Colors.white),
                onPressed: _busy ? null : _leave,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(context.l10n.leaveWorkspace),
              )),
        ],
      ]),
    );
  }
}

// ── shared building blocks ──────────────────────────────────────────────────

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GlassSurface(
      borderRadius: BorderRadius.circular(AppShape.cardOf(context)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: ShapeDecoration(
                  color: ThemeRoles.wellFill(context),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14))),
              child: Icon(icon, size: 21, color: ThemeRoles.wellInk(context)),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800))),
            if (trailing != null) trailing!,
          ]),
          const SizedBox(height: 16),
          child,
        ]),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: math.max(92, (MediaQuery.sizeOf(context).width - 120) / 5),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: AppSurfaces.cardDecoration(context, radius: AppShape.inner),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(height: 8),
        Text('$value',
            style: const TextStyle(
                fontSize: 24, letterSpacing: -.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant)),
      ]),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.member,
    required this.isMe,
    required this.isOwner,
    required this.canManage,
    required this.onRole,
    required this.onRemove,
  });

  final Map<String, dynamic> member;
  final bool isMe;
  final bool isOwner;
  final bool canManage;
  final ValueChanged<String> onRole;
  final VoidCallback onRemove;

  String get _handle => member['handle'] as String? ?? 'user';
  String get _role => member['role'] as String? ?? 'member';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final roleColor = switch (_role) {
      'owner' => AppColors.cyanOf(context),
      'admin' => AppColors.warningOf(context),
      _ => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AppAvatar(_handle.isEmpty ? '?' : _handle[0].toUpperCase(),
          color: colors.primary,
          avatar: '${member['avatar'] ?? ''}',
          identity: '${member['id'] ?? member['account_id'] ?? ''}'),
      title: Row(children: [
        Flexible(
            child: Text('@$_handle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700))),
        if (isMe) ...[
          const SizedBox(width: 6),
          MiniTag('YOU', AppColors.primaryOf(context)),
        ],
      ]),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: MiniTag(_role.toUpperCase(), roleColor),
      ),
      trailing: canManage && !isOwner && !isMe
          ? AppPopupMenuButton<String>(
              tooltip: context.l10n.manageMember,
              onSelected: (value) {
                if (value == 'remove') {
                  onRemove();
                } else {
                  onRole(value);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                    value: 'member', child: Text(context.l10n.setAsMember)),
                PopupMenuItem(
                    value: 'admin', child: Text(context.l10n.setAsAdmin)),
                PopupMenuItem(
                    value: 'guest', child: Text(context.l10n.setAsGuest)),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'remove',
                  child: Text(context.l10n.removeFromWorkspace,
                      style: TextStyle(color: AppColors.dangerOf(context))),
                ),
              ],
            )
          : null,
    );
  }
}

/// Result of the invite dialog.
class AccountInvite {
  const AccountInvite(
      {required this.id, required this.handle, this.role = 'member'});
  final String id;
  final String handle;
  final String role;
}

class _InviteDialog extends StatefulWidget {
  const _InviteDialog({required this.dependencies});
  final AppDependencies dependencies;
  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final controller = TextEditingController();
  List<Map<String, dynamic>> _results = const [];
  bool _searching = false;
  String? _inviteeId;
  String _role = 'member';

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    setState(() => _searching = true);
    try {
      final users =
          await widget.dependencies.service.searchUsers(query.trim(), limit: 8);
      if (!mounted) return;
      setState(() {
        _results = users
            .map((u) => {'id': u.id, 'handle': u.handle, 'avatar': u.avatar})
            .toList();
        _searching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.inviteToWorkspace),
      content: SizedBox(
        width: 380,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: controller,
            autofocus: true,
            onChanged: _search,
            decoration: InputDecoration(
                labelText: context.l10n.searchByHandle,
                prefixIcon: const Icon(Icons.search_rounded)),
          ),
          const SizedBox(height: 14),
          if (_searching)
            const SkeletonList(itemCount: 2, padding: EdgeInsets.zero)
          else if (_results.isNotEmpty)
            ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView(shrinkWrap: true, children: [
                  for (final user in _results)
                    RadioListTile<String>(
                      dense: true,
                      value: user['id'] as String,
                      groupValue: _inviteeId,
                      onChanged: (v) => setState(() => _inviteeId = v),
                      title: Text('@${user['handle']}',
                          style: const TextStyle(fontSize: 13)),
                      secondary: AppAvatar(
                          '${user['handle'] ?? '?'}'.isEmpty
                              ? '?'
                              : '${user['handle']}'[0].toUpperCase(),
                          color: Theme.of(context).colorScheme.primary,
                          radius: 14,
                          avatar: '${user['avatar'] ?? ''}',
                          identity: '${user['id'] ?? ''}'),
                    ),
                ])),
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              const Text('Role: ', style: TextStyle(fontSize: 12)),
              for (final role in const ['member', 'admin', 'guest'])
                ChoiceChip(
                  label: Text(role, style: const TextStyle(fontSize: 11)),
                  selected: _role == role,
                  onSelected: (_) => setState(() => _role = role),
                ),
            ],
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel)),
        FilledButton(
          onPressed: _inviteeId == null
              ? null
              : () {
                  final user = _results.firstWhere((u) => u['id'] == _inviteeId,
                      orElse: () => const {});
                  Navigator.pop(
                      context,
                      AccountInvite(
                          id: _inviteeId!,
                          handle: user['handle'] as String? ?? '',
                          role: _role));
                },
          child: Text(context.l10n.sendInvite),
        ),
      ],
    );
  }
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.label,
    required this.confirmLabel,
  });
  final String title;
  final String label;
  final String confirmLabel;
  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) Navigator.pop(context, v.trim());
          },
          decoration: InputDecoration(labelText: widget.label),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel)),
        FilledButton(
          onPressed: () {
            final v = controller.text.trim();
            if (v.isNotEmpty) Navigator.pop(context, v);
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Open the space settings panel as a responsive floating panel.
Future<void> showSpaceSettings(
  BuildContext context, {
  required AppDependencies dependencies,
  required Workspace space,
  VoidCallback? onExit,
  ValueChanged<Workspace>? onUpdated,
}) =>
    showFloatingPanel(
      context,
      SpaceSettingsPanel(
        dependencies: dependencies,
        space: space,
        onExit: onExit,
        onUpdated: onUpdated,
      ),
      maxWidth: 720,
      barrierLabel: context.l10n.workspaceSettings,
    );
