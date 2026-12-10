import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_dependencies.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_chrome.dart';
import '../../data/models/bot.dart';
import '../../data/models/post.dart';
import '../../features/search_feed/presentation/feed_post_card.dart';
import '../../features/search_feed/presentation/search_feed_view_model.dart'
    show feedPostFromServer;
import 'avatar.dart';
import 'avatar_editor.dart';
import 'mini_tag.dart';
import 'overlay_panels.dart';
import 'panel_empty.dart';
import 'settings_kit.dart';
import 'skeleton.dart';
import 'sky_ui.dart';

/// User profile sheet shown from the profile menu. Server-backed: the header
/// shows the signed-in account, the stats reflect the live wallet/bots/posts,
/// and the composer publishes a real post.
class UserProfileSheet extends StatefulWidget {
  const UserProfileSheet({
    super.key,
    required this.dependencies,
    this.embedded = false,
  });

  final AppDependencies dependencies;

  /// Draw the profile in the settings page instead of a floating sheet.
  final bool embedded;

  @override
  State<UserProfileSheet> createState() => _UserProfileSheetState();
}

class _UserProfileSheetState extends State<UserProfileSheet> {
  final composer = TextEditingController();
  List<SocialPost> _posts = const [];
  int _balance = 0;
  int _bots = 0;
  int _workspaces = 0;
  bool _loading = true;
  bool _publishing = false;
  String _displayName = '';
  String _bio = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    composer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final service = widget.dependencies.service;
    try {
      final tree = await service.fetchMyMetadata();
      final profile = tree['profile'];
      if (profile is Map && mounted) {
        setState(() {
          _displayName = profile['displayName']?.toString().trim() ?? '';
          _bio = profile['bio']?.toString().trim() ?? '';
        });
      }
    } catch (_) {}
    try {
      final me = widget.dependencies.sessionController.session?.accountId ?? '';
      final results = await Future.wait([
        service.fetchUserPosts(me),
        service.fetchWallet(),
        service.fetchBots(),
        service.fetchSpaces(),
      ]);
      if (!mounted) return;
      setState(() {
        _posts = (results[0] as List).cast<SocialPost>();
        _balance = (results[1] as Wallet).available;
        _bots = (results[2] as List).length;
        _workspaces = (results[3] as List).length;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _share() async {
    final session = widget.dependencies.sessionController.session;
    final id = session?.accountId ?? '';
    if (id.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.accountIdCopied)));
  }

  Future<void> _edit() async {
    final deps = widget.dependencies;
    String displayName = '';
    String bio = '';
    try {
      final tree = await deps.service.fetchMyMetadata();
      final profile = tree['profile'];
      if (profile is Map) {
        displayName = profile['displayName']?.toString() ?? '';
        bio = profile['bio']?.toString() ?? '';
      }
    } catch (_) {}
    if (!mounted) return;
    final result = await showAppDialog<_EditProfileResult>(
      context: context,
      builder: (_) => _EditProfileDialog(displayName: displayName, bio: bio),
    );
    if (result == null || !mounted) return;
    try {
      await deps.service.updateMetadata([
        {
          'op': 'set',
          'path': 'profile/displayName',
          'value': result.displayName,
        },
        {'op': 'set', 'path': 'profile/bio', 'value': result.bio},
      ]);
      if (!mounted) return;
      setState(() {
        _displayName = result.displayName;
        _bio = result.bio;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.profileUpdated)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.updateFailed(e))));
    }
  }

  Future<void> _publish() async {
    final body = composer.text.trim();
    if (body.isEmpty || _publishing) return;
    setState(() => _publishing = true);
    try {
      await widget.dependencies.service.createPost(body);
      composer.clear();
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.publishFailed(e))));
    }
    if (!mounted) return;
    setState(() => _publishing = false);
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.dependencies.sessionController.session;
    final handle = session?.handle ?? 'guest';
    final initials = handle.isEmpty ? '?' : handle[0].toUpperCase();
    final embedded = widget.embedded;
    return ListView(
      shrinkWrap: embedded,
      physics: embedded ? const NeverScrollableScrollPhysics() : null,
      padding: embedded
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(
              AppSpacing.lg - 4,
              AppSpacing.md,
              AppSpacing.lg - 4,
              AppSpacing.xl,
            ),
      children: [
        _ProfileHeader(
          initials: initials,
          handle: handle,
          displayName: _displayName,
          bio: _bio,
          avatar: AvatarEditor(
            service: widget.dependencies.service,
            avatar: widget.dependencies.sessionController.avatar,
            initials: initials,
            radius: 34,
            subject: context.l10n.profilePicture,
            enabled: session?.isLoggedIn ?? false,
            identity: session?.accountId ?? '',
            onChanged: (id) async {
              await widget.dependencies.sessionController.setAvatar(id);
              if (mounted) setState(() {});
            },
          ),
          onShare: _share,
          onEdit: _edit,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (embedded)
          _ProfileStatsStrip(
            posts: _posts.length,
            bots: _bots,
            balance: _balance,
            workspaces: _workspaces,
          )
        else
          _ProfileStats(
            balance: _balance,
            bots: _bots,
            posts: _posts.length,
            workspaces: _workspaces,
          ),
        SizedBox(height: embedded ? AppSpacing.lg : AppSpacing.sm + 2),
        SoftCard(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            children: [
              Row(
                children: [
                  AppAvatar(
                    initials,
                    color: AppColors.primaryOf(context),
                    radius: 17,
                    image: widget.dependencies.service.avatarImage(
                      widget.dependencies.sessionController.avatar,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm - 2),
                  Expanded(
                    child: TextField(
                      controller: composer,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration.collapsed(
                        hintText: context.l10n.shareAThesisChartOrSignal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm - 2),
              Row(
                children: [
                  if (!embedded) ...[
                    _ProfileComposerAction(
                      icon: Icons.show_chart_rounded,
                      label: context.l10n.chart,
                    ),
                    _ProfileComposerAction(
                      icon: Icons.image_outlined,
                      label: context.l10n.media,
                    ),
                    _ProfileComposerAction(
                      icon: Icons.tag_rounded,
                      label: context.l10n.ticker,
                    ),
                  ],
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _publishing ? null : _publish,
                    icon: const Icon(Icons.arrow_upward_rounded, size: 17),
                    label: Text(_publishing ? context.l10n.publishing : context.l10n.publish),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg - 2),
        if (embedded)
          SettingsCaption(
            context.l10n.yourPosts,
            trailing: SoftMetaChip(label: '${_posts.length}'),
          )
        else
          SkySectionHeader(
            dense: true,
            title: context.l10n.signalStream,
            subtitle: context.l10n.yourPublishedPosts,
            icon: Icons.sensors_rounded,
            actions: [
              SoftMetaChip(label: '${_posts.length}'),
              IconButton(
                tooltip: context.l10n.filterPosts,
                onPressed: () {},
                icon: const Icon(Icons.tune_rounded, size: 19),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.xs),
        if (_loading)
          const SkeletonList(itemCount: 2, item: SkeletonPost())
        else if (_posts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: PanelEmpty(
              compact: true,
              icon: Icons.edit_note_rounded,
              title: context.l10n.noPostsYet,
              message: context.l10n.publishYourFirstSignalAbove,
            ),
          )
        else
          ..._posts.map(
            (p) => FeedPostCard(
              key: ValueKey('my-post-${p.id}'),
              post: feedPostFromServer(p),
              dependencies: widget.dependencies,
              onToggleLike: () => _toggleLike(p),
              onEdited: (body) => _replace(
                p.id,
                (old) => old.copyWith(body: body, editedAt: DateTime.now()),
              ),
              onDeleted: () => setState(
                () => _posts = _posts.where((old) => old.id != p.id).toList(),
              ),
              onShared: _load,
            ),
          ),
      ],
    );
  }

  void _replace(String id, SocialPost Function(SocialPost) change) => setState(
    () => _posts = [for (final p in _posts) p.id == id ? change(p) : p],
  );

  Future<void> _toggleLike(SocialPost post) async {
    final liked = !post.likedByMe;
    _replace(
      post.id,
      (p) => p.withLike(
        likes: liked ? p.likes + 1 : (p.likes > 0 ? p.likes - 1 : 0),
        likedByMe: liked,
      ),
    );
    try {
      if (liked) {
        await widget.dependencies.service.likePost(post.id);
      } else {
        await widget.dependencies.service.unlikePost(post.id);
      }
    } catch (_) {
      if (mounted) _replace(post.id, (_) => post);
    }
  }
}

class _ProfileComposerAction extends StatelessWidget {
  const _ProfileComposerAction({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    visualDensity: VisualDensity.compact,
    onPressed: () {},
    icon: Icon(icon, size: 18),
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.initials,
    required this.handle,
    this.displayName = '',
    this.bio = '',
    this.avatar,
    this.onShare,
    this.onEdit,
  });
  final String initials;
  final String handle;
  final String displayName;
  final String bio;

  /// The account's avatar; its initials when not given.
  final Widget? avatar;
  final VoidCallback? onShare;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 500;
        return SoftCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Container(
                height: compact ? 76 : 92,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [
                      scheme.primary,
                      scheme.tertiary,
                      AppColors.cyanOf(context),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -24,
                      top: -34,
                      child: Icon(
                        Icons.blur_circular_rounded,
                        size: 144,
                        color: Colors.white.withValues(alpha: .17),
                      ),
                    ),
                    PositionedDirectional(
                      start: 18,
                      top: 14,
                      child: MiniTag(context.l10n.data('MEMBER'), Colors.white),
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -27),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          avatar ??
                              Builder(
                                builder: (context) {
                                  const radius = 34.0;
                                  final size = radius * 2;
                                  final corners = context.avatarBorderRadius(
                                    size,
                                  );
                                  final scheme = Theme.of(context).colorScheme;
                                  return HaloRing(
                                    pad: 3,
                                    borderRadius: corners,
                                    child: AvatarFace(
                                      size: size,
                                      borderRadius: corners,
                                      backgroundColor:
                                          scheme.surfaceContainerHighest,
                                      child: Text(
                                        initials,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          const Spacer(),
                          IconButton.filledTonal(
                            tooltip: context.l10n.shareProfile,
                            onPressed: onShare,
                            icon: const Icon(Icons.ios_share_rounded, size: 18),
                          ),
                          const SizedBox(width: AppSpacing.xs - 2),
                          FilledButton.tonalIcon(
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: Text(context.l10n.edit),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm - 3),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName.isEmpty ? handle : displayName,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: scheme.onSurface,
                              ),
                            ),
                            Text(
                              '@$handle',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (bio.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  bio,
                                  style: TextStyle(
                                    height: 1.4,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm - 2),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Single profile stat metric used across profile surfaces.
class ProfileStat extends StatelessWidget {
  const ProfileStat(this.value, this.label, {super.key, this.onTap});
  final String value, label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SoftCard(
      onTap: onTap,
      radius: 15,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 9, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({
    required this.balance,
    required this.bots,
    required this.posts,
    required this.workspaces,
  });
  final int balance;
  final int bots;
  final int posts;
  final int workspaces;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 7.0;
      final columns = math.max(
        2,
        math.min(4, ((box.maxWidth + gap) / (120 + gap)).floor()),
      );
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      final items = [
        ProfileStat('$posts', context.l10n.posts),
        ProfileStat('$bots', context.l10n.bots),
        ProfileStat('$balance', context.l10n.credits),
        ProfileStat('$workspaces', context.l10n.workspaces),
      ];
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: items
            .map((item) => SizedBox(width: width, child: item))
            .toList(),
      );
    },
  );
}

/// The four profile numbers in one card, split by hairlines.
class _ProfileStatsStrip extends StatelessWidget {
  const _ProfileStatsStrip({
    required this.posts,
    required this.bots,
    required this.balance,
    required this.workspaces,
  });
  final int posts;
  final int bots;
  final int balance;
  final int workspaces;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cells = [
      ('$posts', appL10n.data('Posts')),
      ('$bots', appL10n.data('Bots')),
      ('$balance', appL10n.data('Credits')),
      ('$workspaces', appL10n.data('Spaces')),
    ];
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              if (i > 0)
                VerticalDivider(
                  width: 1,
                  color: scheme.outlineVariant.withValues(alpha: .5),
                ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      cells[i].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cells[i].$2,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditProfileResult {
  const _EditProfileResult(this.displayName, this.bio);
  final String displayName;
  final String bio;
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.displayName, required this.bio});
  final String displayName;
  final String bio;
  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final nameController = TextEditingController(text: widget.displayName);
  late final bioController = TextEditingController(text: widget.bio);

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.editProfile),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(labelText: context.l10n.displayName),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: bioController,
              maxLines: 3,
              decoration: InputDecoration(labelText: context.l10n.bio),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _EditProfileResult(
              nameController.text.trim(),
              bioController.text.trim(),
            ),
          ),
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}
