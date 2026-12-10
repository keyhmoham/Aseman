import 'package:flutter/material.dart';

import '../../../app_dependencies.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/shell_layout.dart';
import '../../../core/theme/shell_layout_builder.dart';
import '../../../shared/widgets/overlay_panels.dart';
import '../../../shared/widgets/scroll_header.dart';
import '../../../shared/widgets/segmented_tab_bar.dart';
import '../../agents/presentation/agents_screen.dart';
import 'market_screen.dart';
import 'themes_store_screen.dart';

/// Decillion Store: Library for what you own, Discover for what you can
/// install, Themes for installable visual packs.
///
/// On a phone it is a full page like Settings, and the whole page (title,
/// sections, search) scrolls; wider screens keep the floating panel.
Future<void> showBotsStore(
  BuildContext context,
  AppDependencies dependencies,
) {
  if (MediaQuery.sizeOf(context).width < Breakpoints.compact) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SafeArea(child: BotsStoreScreen(dependencies: dependencies, page: true)),
        ),
      ),
    );
  }
  return showFloatingPanel(
    context,
    BotsStoreScreen(dependencies: dependencies),
    maxWidth: 920,
  );
}

class BotsStoreScreen extends StatelessWidget {
  const BotsStoreScreen({
    super.key,
    required this.dependencies,
    this.fullPage = false,
    this.page = false,
  });

  final AppDependencies dependencies;

  /// A pushed route (a phone): a back button leads the header.
  final bool page;

  /// When the screen is a shell destination rather than a floating panel,
  /// there is no route to close and the close control is omitted.
  final bool fullPage;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < Breakpoints.compact;
    final tabs = storeTabsOf(context);
    final resolved = tabs.isEmpty
        ? [
            ShellTabMeta(
                FeatureSlots.storeLibrary, context.l10n.libraryLabel, Icons.grid_view_rounded),
            ShellTabMeta(FeatureSlots.storeDiscover, context.l10n.discover,
                Icons.travel_explore_rounded),
            ShellTabMeta(
                FeatureSlots.storeThemes, context.l10n.themes, Icons.palette_rounded),
          ]
        : tabs;
    Widget pageFor(String slot) => switch (slot) {
      FeatureSlots.storeLibrary => AgentsScreen(
          dependencies: dependencies,
          embedded: true,
        ),
      FeatureSlots.storeDiscover => MarketScreen(
          dependencies: dependencies,
          embedded: true,
        ),
      FeatureSlots.storeThemes => ThemesStoreScreen(
          dependencies: dependencies,
          embedded: true,
        ),
      _ => const SizedBox.shrink(),
    };
    if (compact) {
      // One scrolling page: the bar is the first thing in whichever list is
      // showing, so it scrolls away with it.
      return DefaultTabController(
        length: resolved.length,
        child: Builder(
          builder: (context) {
            final controller = DefaultTabController.of(context);
            return Padding(
              padding: AppSpacing.panelPadding(compact).copyWith(bottom: 0),
              child: ScrollHeaderScope(
                header: _StoreBar(
                  tabs: resolved,
                  controller: controller,
                  onBack: page ? () => Navigator.pop(context) : null,
                  onClose: page || fullPage ? null : () => Navigator.pop(context),
                ),
                child: SelectedTabPage(
                  controller: controller,
                  pages: [for (final tab in resolved) pageFor(tab.slot)],
                ),
              ),
            );
          },
        ),
      );
    }
    return DefaultTabController(
      length: resolved.length,
      child: Padding(
        padding: AppSpacing.panelPadding(compact).copyWith(bottom: 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StoreBar(
              tabs: resolved,
              onClose: fullPage ? null : () => Navigator.pop(context),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: TabBarView(
                children: [for (final tab in resolved) pageFor(tab.slot)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Title and store sections on one band. Subtitles and section captions
/// used to stack under this and push the catalog down.
class _StoreBar extends StatelessWidget {
  const _StoreBar({required this.tabs, this.onClose, this.onBack, this.controller});

  final List<ShellTabMeta> tabs;
  final VoidCallback? onClose;

  /// A back button in place of the store mark, for a page of its own.
  final VoidCallback? onBack;

  /// The tabs' controller, given explicitly because the bar can be drawn
  /// inside another page's own tab controller.
  final TabController? controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final title = Text(
      context.l10n.decillionStore,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.3,
          ),
    );
    final Widget mark = onBack == null
        ? Icon(Icons.storefront_rounded, size: 18, color: scheme.primary)
        : IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          );
    final sections = SegmentedTabBar(
      controller: controller,
      alignment: AlignmentDirectional.centerStart,
      labels: [for (final t in tabs) context.l10n.data(t.label)],
      icons: [for (final t in tabs) t.icon],
    );
    final close = onClose == null
        ? null
        : IconButton(
            tooltip: context.l10n.close,
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
          );
    return LayoutBuilder(
      builder: (context, box) {
        final stacked = box.maxWidth < 560;
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  mark,
                  const SizedBox(width: 8),
                  Expanded(child: title),
                  if (close != null) close,
                ],
              ),
              const SizedBox(height: 4),
              sections,
            ],
          );
        }
        return Row(
          children: [
            mark,
            const SizedBox(width: 8),
            title,
            const SizedBox(width: 14),
            Expanded(child: sections),
            if (close != null) close,
          ],
        );
      },
    );
  }
}
