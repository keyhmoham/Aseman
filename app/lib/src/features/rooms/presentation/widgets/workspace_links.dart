import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../data/services/buddy_service.dart';
import '../../../../shared/widgets/overlay_panels.dart';
import '../../../desk/presentation/desk_controller.dart';
import '../../../desk/presentation/web/web_page_frame.dart';
import 'attachment_bubble.dart';
import 'proxy_webview.dart';

/// Resolve server report links through the current signed-in workspace client.
/// Never attach credentials to an arbitrary external URL from model output.
Future<void> openWorkspaceLink(
    BuildContext context, BuddyService service, String link) async {
  try {
    final uri = Uri.tryParse(link);
    if (uri == null) throw FormatException(context.l10n.invalidLink);
    if (uri.scheme == 'attachment' &&
        RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(uri.host) &&
        uri.path.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment) {
      final file = await service.fetchFile(uri.host);
      if (!context.mounted) return;
      await showAppDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
                title: Text(context.l10n.deliveredFile),
                content: AttachmentBubble(
                    file: file,
                    headers: service.authHeaders(),
                    resolveUrl: (file) => service.fileContentUrl(file.id),
                    fetchBytes: (file) => service.downloadFile(file.id)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(context.l10n.close))
                ],
              ));
      return;
    }
    if (!uri.hasScheme &&
        !uri.hasAuthority &&
        RegExp(r'^/v1/proxy/[0-9a-fA-F]{32}/').hasMatch(uri.path)) {
      await openWorkspacePage(context, service, link, title: context.l10n.websitePreview);
      return;
    }
    if (!['http', 'https', 'mailto'].contains(uri.scheme)) {
      throw FormatException(context.l10n.unsupportedLink);
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError(context.l10n.couldNotOpenLink);
    }
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              context.l10n.couldNotOpenThisLinkThe)));
  }
}

/// Where a page of the space opens: on the room's desk, as a card window
/// next to tools' frontends, when a desk is on screen; else full screen in
/// the app where it can show pages; else in the browser.
enum WorkspacePageTarget { desk, screen, browser }

WorkspacePageTarget workspacePageTarget(BuildContext context) =>
    DeskScope.maybeOf(context) != null
        ? WorkspacePageTarget.desk
        : webPageFrameSupported
            ? WorkspacePageTarget.screen
            : WorkspacePageTarget.browser;

/// Opens [page] (a preview gateway path, /v1/proxy/<id>/…) in the app.
Future<void> openWorkspacePage(
    BuildContext context, BuddyService service, String page,
    {required String title}) async {
  switch (workspacePageTarget(context)) {
    case WorkspacePageTarget.desk:
      await DeskScope.maybeOf(context)!.openPage(page, title: title);
    case WorkspacePageTarget.screen:
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) =>
              ProxyWebView(title: title, service: service, page: page)));
    case WorkspacePageTarget.browser:
      if (!await launchUrl(Uri.parse(service.proxyUrl(page)),
          mode: LaunchMode.externalApplication)) {
        throw StateError(context.l10n.couldNotOpenPreview);
      }
  }
}
