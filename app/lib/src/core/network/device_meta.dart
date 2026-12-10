import 'package:flutter/foundation.dart';
import '../l10n/l10n.dart';

/// Local description of this install, stamped onto the session row
/// (`auth.session_update`).
Map<String, dynamic> thisDeviceMeta() {
  final platform = defaultTargetPlatform;
  var label = switch (platform) {
    TargetPlatform.iOS => 'iPhone',
    TargetPlatform.android => appL10n.android,
    TargetPlatform.macOS => appL10n.mac,
    TargetPlatform.windows => appL10n.windows,
    TargetPlatform.linux => appL10n.linux,
    _ => kIsWeb ? appL10n.webBrowser : appL10n.thisDevice,
  };
  String? userAgent;
  if (kIsWeb) {
    // Avoid dart:html so the same library builds for mobile.
    label = appL10n.webBrowser;
  }
  return {
    'label': label,
    'platform': kIsWeb
        ? 'web'
        : switch (platform) {
            TargetPlatform.iOS => 'ios',
            TargetPlatform.android => 'android',
            TargetPlatform.macOS => 'macos',
            TargetPlatform.windows => 'windows',
            TargetPlatform.linux => 'linux',
            _ => 'unknown',
          },
    if (userAgent != null) 'user_agent': userAgent,
  };
}
