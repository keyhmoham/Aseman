import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/halo_ring_cache.dart';
import '../../core/theme/theme_chrome.dart';
import '../../data/services/buddy_service.dart';
import 'avatar_face.dart';
import 'overlay_panels.dart';
import 'sky_ui.dart';

/// The largest picture taken as an avatar.
const int maxAvatarBytes = 5 * 1024 * 1024;

const _avatarTypes = [
  XTypeGroup(
    label: 'Pictures',
    extensions: ['png', 'jpg', 'jpeg', 'gif', 'webp'],
    mimeTypes: ['image/png', 'image/jpeg', 'image/gif', 'image/webp'],
    uniformTypeIdentifiers: ['public.image'],
    webWildCards: ['image/*'],
  ),
];

String _mimeOf(String name) => switch (name.split('.').last.toLowerCase()) {
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

/// An avatar (of the account, a workspace, an agent or an app) that whoever
/// may change it changes in place: tapping it offers to upload a picture, or
/// to remove the one it has. [onChanged] saves the chosen picture's file id
/// ("" when removed) and throws when it could not be saved.
class AvatarEditor extends StatefulWidget {
  const AvatarEditor({
    super.key,
    required this.service,
    required this.avatar,
    required this.initials,
    required this.onChanged,
    this.color,
    this.filled = false,
    this.radius = 30,
    this.enabled = true,
    this.subject = 'avatar',
    this.identity = '',
    this.agent = false,
  });

  final BuddyService service;

  /// The current avatar: a stored picture's id, "" when there is none.
  final String avatar;

  /// Shown when there is no picture, or while it loads.
  final String initials;
  final Future<void> Function(String fileId) onChanged;

  /// The avatar's hue; the theme's primary color when not given.
  final Color? color;

  /// A solid fill in [color] rather than a tonal one.
  final bool filled;

  /// Face radius in logical pixels (diameter is `radius * 2`).
  final double radius;

  /// False shows the avatar without offering to change it.
  final bool enabled;

  /// What the avatar is called in its menu and messages.
  final String subject;

  /// Person account id or agent id — binds the ring gradient in local cache.
  final String identity;

  /// When true, [identity] is treated as an agent id.
  final bool agent;

  @override
  State<AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<AvatarEditor> {
  late String _avatar = widget.avatar;
  bool _busy = false;

  @override
  void didUpdateWidget(AvatarEditor old) {
    super.didUpdateWidget(old);
    if (old.avatar != widget.avatar) _avatar = widget.avatar;
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _change() async {
    final choice = await showAppPicker<String>(
      context: context,
      anchor: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined),
              title: Text(
                _avatar.isEmpty ? context.l10n.uploadAPicture : context.l10n.uploadANewPicture,
              ),
              subtitle: Text(context.l10n.pngJpegGifOrWebpUp),
              onTap: () => Navigator.pop(context, 'upload'),
            ),
            if (_avatar.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.hide_image_outlined),
                title: Text(context.l10n.removeThe(widget.subject)),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'upload') await _upload();
    if (choice == 'remove') await _save('');
  }

  Future<void> _upload() async {
    final XFile? picked;
    try {
      picked = await openFile(acceptedTypeGroups: _avatarTypes);
    } catch (e) {
      _say(context.l10n.thePictureCouldNotBeOpened(e));
      return;
    }
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) throw FormatException(context.l10n.theFileIsEmpty);
      if (bytes.length > maxAvatarBytes) {
        _say(context.l10n.isLargerThan5Mb(picked.name));
        return;
      }
      final mime = picked.mimeType?.startsWith('image/') == true
          ? picked.mimeType!
          : _mimeOf(picked.name);
      final id = await widget.service.uploadAvatar(
        name: picked.name,
        mime: mime,
        bytes: bytes,
      );
      await _save(id);
    } catch (e) {
      _say(context.l10n.theCouldNotBeChanged(widget.subject, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(String fileId) async {
    setState(() => _busy = true);
    try {
      await widget.onChanged(fileId);
      if (!mounted) return;
      setState(() => _avatar = fileId);
      _say(
        fileId.isEmpty
            ? context.l10n.theWasRemoved(widget.subject)
            : context.l10n.theWasChanged(widget.subject),
      );
    } catch (e) {
      _say(context.l10n.theCouldNotBeChanged(widget.subject, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = widget.color ?? scheme.primary;
    final image = widget.service.avatarImage(_avatar);
    final radius = widget.radius;
    final size = radius * 2;
    final corners = context.avatarBorderRadius(size);
    final ringId = widget.agent
        ? HaloRingCache.agent(widget.identity)
        : HaloRingCache.person(widget.identity);
    final avatar = HaloRing(
      identity: ringId,
      accent: color,
      borderRadius: corners,
      child: AvatarFace(
        size: size,
        borderRadius: corners,
        backgroundColor: widget.filled ? color : color.withValues(alpha: .18),
        foregroundImage: image,
        onImageError: image == null ? null : (_, __) {},
        child: Text(
          widget.initials,
          style: TextStyle(
            color: widget.filled ? scheme.onPrimary : color,
            fontWeight: FontWeight.w800,
            fontSize: (radius * .62).clamp(10, 26).toDouble(),
          ),
        ),
      ),
    );
    if (!widget.enabled) return avatar;
    final badge = (radius * .62).clamp(16, 26).toDouble();
    final badgeCorners = context.avatarBorderRadius(badge);
    return Tooltip(
      message: context.l10n.changeThe(widget.subject),
      child: Semantics(
        button: true,
        label: context.l10n.changeThe(widget.subject),
        child: InkWell(
          borderRadius: corners,
          onTap: _busy ? null : _change,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              avatar,
              if (_busy)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: corners,
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: .35),
                      child: const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: badge,
                  height: badge,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: badgeCorners,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: badge * .6,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
