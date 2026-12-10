import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_shape.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_surfaces.dart';
import 'glass_surface.dart';

/// The rounded glass pill that floats over the top of a chat: the frame the
/// collapsing [FloatingChatHeader] sits in, and what a chat shows in its place
/// while selecting messages or searching, so the bar never changes shape.
///
/// [collapse] runs 0 (expanded) → 1 (collapsed); the glass gets denser as the
/// bar shrinks so messages scrolling under it stay out of the way of its text.
class FloatingChatPill extends StatelessWidget {
  const FloatingChatPill({
    super.key,
    required this.height,
    required this.child,
    this.collapse = 1,
  });

  final double height;
  final double collapse;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.fromLTRB(8, 4 + 2 * (1 - collapse), 8, 4),
        child: GlassSurface(
          alpha: AppSurfaces.cardAlphaOf(context) * (0.5 + 0.45 * collapse),
          blur: AppSurfaces.blurSigmaOf(context),
          borderRadius: AppShape.borderRadius(context, 20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Collapsing app bar shared by agent, person and messenger chats.
/// [avatarBuilder] supplies the face (configurable humanoid vs the peer's
/// picture).
///
/// It is the floating pill of the Decillion chats: the avatar and subtitle
/// shrink away as [collapse] goes 0 → 1, leaving a slim bar with the avatar,
/// the title and the actions.
class FloatingChatHeader extends StatelessWidget {
  const FloatingChatHeader({
    super.key,
    required this.height,
    required this.collapse,
    required this.title,
    required this.subtitle,
    required this.avatarBuilder,
    this.leading,
    this.onCustomize,
    this.onRoom,
    this.actions = const [],
    this.menu,
    this.onTap,
    this.titleKey,
    this.subtitleKey,
    this.subtitleColor,
    this.subtitleWhenTight = false,
    this.pinSubtitle = false,
  });

  final double height;
  final double collapse;
  final String title;
  final String subtitle;
  final Widget Function(double size) avatarBuilder;
  final Widget? leading;
  final VoidCallback? onCustomize;
  final VoidCallback? onRoom;
  final List<Widget> actions;
  final Widget? menu;

  /// Makes the avatar and title one tap target (e.g. open the group's info).
  final VoidCallback? onTap;

  /// Keys of the tappable avatar + title area and of the subtitle line.
  final Key? titleKey;
  final Key? subtitleKey;

  /// Subtitle colour; the muted default unless something is live (typing).
  final Color? subtitleColor;

  /// On a narrow screen the Decillion bar shows only avatar and title. A chat whose subtitle
  /// carries live state (typing, members) keeps it, and the bar shrinks a little less.
  final bool subtitleWhenTight;

  /// Keeps the subtitle on screen however far the bar has collapsed (something is happening).
  final bool pinSubtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final tight = constraints.maxWidth < 420;
        final keep = tight && subtitleWhenTight;
        final size = keep
            ? 44.0 - 8 * collapse
            : tight
            ? 36.0
            : 92.0 + (36.0 - 92.0) * collapse;
        final subtitleOpacity = pinSubtitle
            ? 1.0
            : tight && !keep
            ? 0.0
            : (1 - collapse * 1.35).clamp(0.0, 1.0);
        final titleSize = keep
            ? 16.0 - collapse
            : tight
            ? 15.0
            : 17.0 - 2.5 * collapse;
        final face = Row(
          children: [
            avatarBuilder(size),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: titleSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.2,
                    ),
                  ),
                  if (subtitleOpacity > 0.05)
                    Opacity(
                      opacity: subtitleOpacity,
                      child: Text(
                        subtitle,
                        key: subtitleKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.15,
                          color: subtitleColor ?? scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
        return FloatingChatPill(
          height: height,
          collapse: collapse,
          child: Row(
            children: [
              if (onRoom != null)
                IconButton(
                  tooltip: context.l10n.libraryLabel,
                  visualDensity: VisualDensity.compact,
                  onPressed: onRoom,
                  icon: const Icon(Icons.menu_rounded, size: 20),
                ),
              if (leading != null) leading!,
              Expanded(
                child: onTap == null
                    ? KeyedSubtree(key: titleKey, child: face)
                    : InkWell(
                        key: titleKey,
                        borderRadius: BorderRadius.circular(AppSpacing.sm),
                        onTap: onTap,
                        child: face,
                      ),
              ),
              if (onCustomize != null)
                IconButton(
                  tooltip: context.l10n.customizeAvatar,
                  visualDensity: VisualDensity.compact,
                  onPressed: onCustomize,
                  icon: const Icon(
                    Icons.face_retouching_natural_outlined,
                    size: 20,
                  ),
                ),
              for (final action in actions)
                IconButtonTheme(
                  data: const IconButtonThemeData(
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  child: action,
                ),
              if (menu != null) menu!,
            ],
          ),
        );
      },
    );
  }
}
