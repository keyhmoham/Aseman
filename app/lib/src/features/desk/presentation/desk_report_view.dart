import 'package:flutter/material.dart';

import '../../../agui/agui.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/services/buddy_service.dart';
import '../../files/presentation/html_preview/html_preview.dart';
import '../../tools/elpian_app/elpian_app_view.dart';
import '../domain/desk_models.dart';
import 'compact_summary.dart';
import 'frontend_presentation.dart';

/// An AG-UI window. On the phone board it is a summary that opens the
/// surface; opened, the surface itself.
class DeskAgUiView extends StatelessWidget {
  const DeskAgUiView({super.key, required this.window});

  final DeskWindow window;

  @override
  Widget build(BuildContext context) {
    final title = window.label.isEmpty ? context.l10n.visualization : window.label;
    if (FrontendPresentation.isCompact(context)) {
      return CompactSummaryView(
        summary: CompactSummary(
          title: title,
          caption: context.l10n.agUiTapToOpen,
          icon: 'dashboard',
        ),
      );
    }
    final raw = window.aguiSurface;
    if (raw == null) {
      return Center(child: Text(context.l10n.emptyAgUiSurface));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: AgUiSurfaceView(
        key: ValueKey('agui-${window.id}'),
        surface: AgUiSurface.fromJson(raw),
        compact: false,
      ),
    );
  }
}

/// A report stored on the desk window: an HTML document or an Elpian
/// program. Same card an on-demand app uses, without a preview server.
class DeskReportView extends StatelessWidget {
  const DeskReportView({
    super.key,
    required this.service,
    required this.window,
    this.spaceId = '',
    this.roomId = '',
  });

  final BuddyService service;
  final DeskWindow window;
  final String spaceId;
  final String roomId;

  @override
  Widget build(BuildContext context) {
    final elpian = window.isElpianReport;
    final title = window.label.isEmpty
        ? (elpian ? appL10n.data('Elpian report') : appL10n.data('Web report'))
        : window.label;
    if (FrontendPresentation.isCompact(context)) {
      return CompactSummaryView(
        summary: CompactSummary(
          title: title,
          caption: elpian
              ? context.l10n.elpianReportTapToOpen
              : context.l10n.webReportTapToOpen,
          icon: elpian ? 'widgets' : 'language',
        ),
      );
    }
    if (elpian) {
      return ElpianAppView(
        key: ValueKey('report-elpian-${window.id}'),
        service: service,
        page: 'desk://report',
        entry: 'report.js',
        code: window.reportProgram,
        spaceId: spaceId,
        roomId: roomId,
        title: title,
      );
    }
    if (!htmlPreviewSupported) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            context.l10n.thisWebReportNeedsAWeb,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return htmlPreview(
      key: ValueKey('report-html-${window.id}'),
      html: window.reportHtml,
    );
  }
}

/// The short tile a pinned report or AG-UI surface shows before it opens.
class DeskKindPreview extends StatelessWidget {
  const DeskKindPreview({super.key, required this.pin});

  final DeskPin pin;

  @override
  Widget build(BuildContext context) {
    final (caption, icon) = pin.isAgui
        ? ('AG-UI', 'dashboard')
        : pin.isElpianReport
            ? (appL10n.data('Elpian report'), 'widgets')
            : pin.isHtmlReport
                ? (appL10n.data('Web report'), 'language')
                : pin.isComputer
                    ? (appL10n.data('Computer'), 'computer')
                    : pin.isFile
                        ? (appL10n.data('File'), 'description')
                        : (appL10n.data('Preview'), 'language');
    final title = pin.label.isEmpty
        ? (pin.isAgui
            ? appL10n.data('Visualization')
            : pin.isElpianReport
                ? 'Elpian report'
                : pin.isHtmlReport
                    ? 'Web report'
                    : pin.isComputer
                        ? 'Computer'
                        : pin.isFile
                            ? 'File'
                            : 'Web page')
        : pin.label;
    return CompactSummaryView(
      summary: CompactSummary(title: title, caption: caption, icon: icon),
    );
  }
}
