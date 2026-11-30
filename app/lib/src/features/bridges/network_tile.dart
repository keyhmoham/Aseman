import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/aseman_tokens.dart';
import '../../core/theme/design_language.dart';
import '../../core/theme/theme_chrome.dart';
import 'platform_traits.dart';

/// A row for a messenger or one of its accounts, laid out as the app's
/// [QuietTile] is (the same padding, type sizes and press feedback) with the
/// network's badge where the tile has an icon.
class NetworkTile extends StatelessWidget {
  const NetworkTile({
    super.key,
    required this.network,
    required this.title,
    this.subtitle,
    this.status,
    this.trailing,
    this.onTap,
    this.dimmed = false,
  });

  final String network;
  final String title;
  final String? subtitle;

  /// A small line of state under the title (a pill or a coloured word).
  final Widget? status;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Not available: drawn quieter and not tappable.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AsemanTokens.maybeOf(context);
    final inkKind = tokens?.control('button').ink ?? tokens?.language.interaction.ink ?? InkKind.ripple;
    final accent = PlatformTraits.of(network).color;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2, vertical: AppSpacing.sm),
      child: Row(children: [
        Opacity(opacity: dimmed ? .45 : 1, child: PlatformBadge(platform: network, size: 34)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: dimmed ? scheme.onSurfaceVariant : scheme.onSurface),
            ),
            if (status != null) Padding(padding: const EdgeInsets.only(top: 2), child: status),
            if (subtitle != null && subtitle!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle!, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, height: 1.3, color: scheme.onSurfaceVariant)),
              ),
          ]),
        ),
        if (trailing != null) ...[const SizedBox(width: AppSpacing.xs), trailing!],
      ]),
    );
    if (onTap == null || dimmed) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashFactory: ThemeChrome.splashFactory(context, ink: inkKind),
        highlightColor: ThemeChrome.pressHighlight(context, accent: accent, ink: inkKind),
        splashColor: ThemeChrome.pressSplash(context, accent: accent, ink: inkKind),
        child: row,
      ),
    );
  }
}
