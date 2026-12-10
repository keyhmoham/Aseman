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
/// On a phone it is a full page like Settings: a fixed app bar, with the
/// sections and search scrolling with the listings; wider screens keep the
/// floating panel.
Future<void> showBotsStore(
  BuildContext context,
  AppDependencies dependencies,
) {
  if (MediaQuery.sizeOf(context).width < Breakpoints.compact) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          // A standard app bar, fixed above the content: back arrow (which
          // follows the reading direction) and the store's title. Only the
          // sections and listings below it scroll.
          appBar: AppBar(title: Text(context.l10n.decillionStore)),
          body: SafeArea(
            top: false,
            child: BotsStoreScreen(dependencies: dependencies, page: true),
          ),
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
      // One scrolling page: the sections bar is the first thing in whichever
      // list is showing, so it scrolls away with it. As a pushed `page` the
      // title and back arrow live in the route's fixed AppBar instead.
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
                  titled: !page,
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
  const _StoreBar({
    required this.tabs,
    this.onClose,
    this.titled = true,
    this.controller,
  });

  final List<ShellTabMeta> tabs;
  final VoidCallback? onClose;

  /// False when an app bar above already carries the title (a page of its
  /// own): only the sections are drawn.
  final bool titled;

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
    final Widget mark = Icon(Icons.storefront_rounded, size: 18, color: scheme.primary);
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
    if (!titled) return sections;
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
