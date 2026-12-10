import 'package:flutter/material.dart';

import '../../../app_dependencies.dart';
import '../../../core/l10n/l10n.dart';
import '../../../elpian/core/media.dart' show ElpianMediaScope;
import '../../computer/computer_view.dart';
import '../../computer/preview_view.dart';
import '../../desk/domain/desk_models.dart';
import '../../desk/presentation/compact_desk.dart';
import '../../desk/presentation/compact_summary.dart';
import '../../desk/presentation/desk_controller.dart';
import '../../desk/presentation/desk_layout_switch.dart';
import '../../desk/presentation/desk_report_view.dart';
import '../../desk/presentation/floating_desk.dart';
import '../../desk/presentation/free_desk.dart';
import '../../desk/presentation/frontend_presentation.dart';
import '../../files/presentation/file_viewer.dart';
import '../../rooms/presentation/widgets/shared_file_viewer.dart';
import '../../tools/data/tools_api.dart';
import '../../tools/elpian_app/elpian_app_view.dart';
import '../../tools/presentation/mcp_app_view.dart';
import '../../tools/presentation/tool_frontend_view.dart';
import '../../tools/runtime/tool_media.dart';

/// Desk surface for a direct chat (per-participant layout from the node).
class DmDeskPanel extends StatelessWidget {
  const DmDeskPanel({
    super.key,
    required this.dependencies,
    required this.controller,
    required this.spaceId,
    required this.roomId,
    required this.title,
    this.topInset = 0,
    this.bottomInset = 0,
    this.board = false,
    this.trailing,
  });

  final AppDependencies dependencies;
  final DeskController controller;
  final String spaceId;
  final String roomId;
  final String title;
  final double topInset;
  final double bottomInset;

  /// Widget grid, as the workspace room desk. Opening one floats its card.
  final bool board;

  /// On a narrow desk, drawn at the right end of its bottom controls, after
  /// the grid / whiteboard switch: the assistant's call button.
  final Widget? trailing;

  Widget _windowContent(BuildContext context, DeskWindow w) =>
      _DmWindowContent(
        dependencies: dependencies,
        spaceId: spaceId,
        roomId: roomId,
        window: w,
      );

  Widget _pinPreview(DeskPin p) {
    if (p.isAgui || p.isHtmlReport || p.isElpianReport) {
      return DeskKindPreview(pin: p);
    }
    if (p.isWeb) {
      return CompactSummaryView(
        summary: CompactSummary(
          title: p.label.isEmpty ? appL10n.webPage : p.label,
          caption: appL10n.preview,
          icon: 'language',
        ),
      );
    }
    if (p.isComputer) {
      return CompactSummaryView(
        summary: CompactSummary(
          title: appL10n.computer,
          caption: appL10n.yourPersonalSandbox,
          icon: 'computer',
        ),
      );
    }
    if (p.isFile) {
      return CompactSummaryView(
        summary: CompactSummary(
          title: p.label.isEmpty ? appL10n.file : p.label,
          caption: appL10n.file,
          icon: 'description',
        ),
      );
    }
    return CompactSummaryView(
      summary: CompactSummary(
        title: p.label.isEmpty ? p.name : p.label,
        caption: p.argsSummary,
        icon: 'apps',
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.widgets_outlined, size: 40, color: scheme.primary),
            const SizedBox(height: 12),
            Text(
              '$title desk',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.appResultsAndYourComputerOpen,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Surface stays full-bleed; bottomInset clears the floating home tab bar.
    final desk = ListenableBuilder(
      listenable: DeskBoardMode.listenable,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          // A desk wider than a small tablet is a free whiteboard.
          if (board && box.maxWidth >= freeDeskWidth) {
            return FreeDesk(
              controller: controller,
              topInset: topInset,
              windowContent: _windowContent,
              pinPreview: _pinPreview,
              emptyState: _empty(context),
            );
          }
          // A narrower one is the widget grid, or the whiteboard if the
          // person switched to it.
          final narrow = DeskBoardMode.narrow(box.maxWidth);
          if (narrow && DeskBoardMode.on) {
            return FreeDesk(
              controller: controller,
              topInset: topInset,
              windowContent: _windowContent,
              pinPreview: _pinPreview,
              emptyState: _empty(context),
              layoutSwitch: const DeskLayoutSwitch(board: true),
              trailing: trailing,
            );
          }
          return board || narrow
              ? CompactDesk(
                  controller: controller,
                  topInset: topInset,
                  floatOnOpen: board,
                  windowContent: _windowContent,
                  pinPreview: _pinPreview,
                  emptyState: _empty(context),
                  layoutSwitch: narrow
                      ? const DeskLayoutSwitch(board: false)
                      : null,
                  trailing: narrow ? trailing : null,
                )
              : FloatingDesk(
                  controller: controller,
                  topInset: topInset,
                  windowContent: _windowContent,
                  pinPreview: _pinPreview,
                  emptyState: _empty(context),
                );
        },
      ),
    );
    final surface = ElpianMediaScope(
      resolver: ToolMedia.forSpace(dependencies.service, spaceId).call,
      child: bottomInset <= 0
          ? desk
          : Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: desk,
            ),
    );
    // The widget grid asks the controller to present a card. Without this
    // layer nothing draws it, so a tap looks like it did nothing.
    if (!board) return surface;
    final pad = MediaQuery.paddingOf(context);
    return _DmWindowPortal(
      layer: ElpianMediaScope(
        resolver: ToolMedia.forSpace(dependencies.service, spaceId).call,
        child: FloatingDesk(
          controller: controller,
          topInset: pad.top,
          bottomInset: pad.bottom,
          captureSurface: false,
          onlyPresented: true,
          showDock: false,
          windowContent: _windowContent,
          pinPreview: (_) => const SizedBox.shrink(),
        ),
      ),
      child: surface,
    );
  }
}

/// Floating cards over the whole window, the way a room desk opens a widget.
class _DmWindowPortal extends StatefulWidget {
  const _DmWindowPortal({required this.layer, required this.child});

  final Widget layer;
  final Widget child;

  @override
  State<_DmWindowPortal> createState() => _DmWindowPortalState();
}

class _DmWindowPortalState extends State<_DmWindowPortal> {
  final OverlayPortalController _portal = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _portal.show();
    });
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _portal,
      overlayLocation: OverlayChildLocation.rootOverlay,
      // See the workspace desk portal: tooltips in a root-overlay card
      // need their own overlay or hovering the chrome crashes the page.
      overlayChildBuilder: (context) => Overlay.wrap(child: widget.layer),
      child: widget.child,
    );
  }
}

class _DmWindowContent extends StatelessWidget {
  const _DmWindowContent({
    required this.dependencies,
    required this.spaceId,
    required this.roomId,
    required this.window,
  });

  final AppDependencies dependencies;
  final String spaceId;
  final String roomId;
  final DeskWindow window;

  @override
  Widget build(BuildContext context) {
    final w = window;
    if (w.isComputer) {
      if (FrontendPresentation.isCompact(context)) {
        return CompactSummaryView(
          summary: CompactSummary(
            title: context.l10n.computer,
            caption: context.l10n.tapToOpen2,
            icon: 'computer',
          ),
        );
      }
      return ComputerSession(
        key: ValueKey('computer-${w.id}'),
        service: dependencies.service,
        spaceId: spaceId,
      );
    }
    if (w.isAgui) return DeskAgUiView(window: w);
    if (w.isHtmlReport || w.isElpianReport) {
      return DeskReportView(
        service: dependencies.service,
        window: w,
        spaceId: spaceId,
        roomId: roomId,
      );
    }
    if (w.isFile) {
      if (FrontendPresentation.isCompact(context)) {
        return CompactSummaryView(
          summary: CompactSummary(
            title: w.label.isEmpty ? context.l10n.file : w.label,
            caption: context.l10n.tapToOpen2,
            icon: 'description',
          ),
        );
      }
      if (w.fileId.isNotEmpty) {
        return SharedFileWindow(
          key: ValueKey('shared-${w.id}-${w.fileId}'),
          service: dependencies.service,
          fileId: w.fileId,
        );
      }
      return WorkspaceFileViewer(
        key: ValueKey('file-${w.id}-${w.filePath}'),
        service: dependencies.service,
        spaceId: spaceId,
        path: w.filePath,
        showHeader: false,
      );
    }
    if (w.isWeb) {
      if (FrontendPresentation.isCompact(context)) {
        return CompactSummaryView(
          summary: CompactSummary(
            title: w.label.isEmpty ? context.l10n.webPage : w.label,
            caption: context.l10n.tapToOpen2,
            icon: 'language',
          ),
        );
      }
      return LivePreview(
        key: ValueKey('web-${w.id}-${w.page}'),
        service: dependencies.service,
        spaceId: spaceId,
        title: w.label,
        page: w.page,
        content: w.elpian.isEmpty
            ? null
            : (_) => ElpianAppView(
                service: dependencies.service,
                page: w.page,
                entry: w.elpian,
                spaceId: spaceId,
                roomId: roomId,
                title: w.label,
              ),
      );
    }
    if (w.isApp) {
      if (FrontendPresentation.isCompact(context)) {
        return CompactSummaryView(
          summary: CompactSummary(
            title: w.microtool.isEmpty ? w.name : w.microtool,
            caption: w.argsSummary,
            icon: 'apps',
          ),
        );
      }
      return McpAppView(
        key: ValueKey('app-${w.id}'),
        api: ToolsApi.of(dependencies.service),
        botId: w.tool,
        spaceId: spaceId,
        roomId: roomId,
        microtool: w.microtool,
        args: w.args,
      );
    }
    return ToolFrontendView(
      key: ValueKey('${w.tool}/${w.microtool}/${w.args}'),
      api: ToolsApi.of(dependencies.service),
      botId: w.tool,
      spaceId: spaceId,
      roomId: roomId,
      userId: dependencies.sessionController.session?.accountId ?? '',
      shown: w.shown,
    );
  }
}
