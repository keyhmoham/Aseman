import 'package:flutter/material.dart';

import '../../data/models/messenger.dart';
import '../tools/ui_kit/qr_encoder.dart';

/// How one network looks and is explained in the app. These are hardcoded on
/// purpose, one entry per network, because they are the app's own words and
/// colours. They are chosen **at runtime** by the id the gateway reports: a
/// network the gateway does not list never appears, and one this table does
/// not know still works, with [PlatformTraits.generic].
class PlatformTraits {
  const PlatformTraits({
    required this.color,
    required this.short,
    required this.connectHint,
    this.identifierKeyboard = TextInputType.text,
  });

  final Color color;

  /// One or two letters for the badge.
  final String short;

  /// What to tell someone before they connect, in the network's own terms.
  final String connectHint;

  /// What the keyboard offers when typing who to message.
  final TextInputType identifierKeyboard;

  static const generic = PlatformTraits(color: Color(0xFF607D8B), short: '#', connectHint: 'Follow the steps to connect your account.');

  static const _all = <String, PlatformTraits>{
    'whatsapp': PlatformTraits(
      color: Color(0xFF25D366),
      short: 'WA',
      connectHint: 'On your phone open WhatsApp → Settings → Linked devices → Link a device, then scan the code shown here.',
      identifierKeyboard: TextInputType.phone,
    ),
    'telegram': PlatformTraits(
      color: Color(0xFF229ED9),
      short: 'TG',
      connectHint: 'Telegram sends a login code to your other Telegram app. You can also scan a code with your phone.',
    ),
    'signal': PlatformTraits(
      color: Color(0xFF3A76F0),
      short: 'SG',
      connectHint: 'On your phone open Signal → Settings → Linked devices → +, then scan the code shown here.',
    ),
    'facebook': PlatformTraits(color: Color(0xFF0084FF), short: 'FB', connectHint: 'You will sign in to Facebook on its own page.'),
    'instagram': PlatformTraits(color: Color(0xFFE4405F), short: 'IG', connectHint: 'You will sign in to Instagram on its own page.'),
    'gmessages': PlatformTraits(
      color: Color(0xFF1A73E8),
      short: 'GM',
      connectHint: 'In Google Messages on your phone open Device pairing and scan the code shown here.',
      identifierKeyboard: TextInputType.phone,
    ),
    'discord': PlatformTraits(
      color: Color(0xFF5865F2),
      short: 'DC',
      connectHint: 'Paste your Discord user token. It gives full access to your account: treat it like a password.',
    ),
    'slack': PlatformTraits(color: Color(0xFF4A154B), short: 'SL', connectHint: 'You will sign in to your Slack workspace on its own page.'),
    'twitter': PlatformTraits(color: Color(0xFF14171A), short: 'X', connectHint: 'You will sign in to X on its own page.'),
    'linkedin': PlatformTraits(color: Color(0xFF0A66C2), short: 'in', connectHint: 'You will sign in to LinkedIn on its own page.'),
    'gvoice': PlatformTraits(color: Color(0xFF34A853), short: 'GV', connectHint: 'You will sign in with your Google account.', identifierKeyboard: TextInputType.phone),
    'bluesky': PlatformTraits(color: Color(0xFF0085FF), short: 'BS', connectHint: 'Use your handle and an app password.'),
    'zulip': PlatformTraits(color: Color(0xFF6492FE), short: 'ZU', connectHint: 'Use your Zulip address and an API key.'),
    'irc': PlatformTraits(color: Color(0xFF607D8B), short: 'IR', connectHint: 'Choose a network and a nickname.'),
    'imessage': PlatformTraits(color: Color(0xFF34C759), short: 'iM', connectHint: ''),
    'googlechat': PlatformTraits(color: Color(0xFF00AC47), short: 'GC', connectHint: ''),
  };

  static PlatformTraits of(String platformId) => _all[platformId] ?? generic;

  /// The ids this table knows (a test checks it covers everything the gateway can list).
  static Iterable<String> get known => _all.keys;
}

/// A round badge for a network.
class PlatformBadge extends StatelessWidget {
  const PlatformBadge({super.key, required this.platform, this.size = 36});
  final String platform;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = PlatformTraits.of(platform);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: t.color, shape: BoxShape.circle),
      child: Text(t.short, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .36)),
    );
  }
}

/// A QR code, drawn from the repository's own encoder (no image from the server).
class QrView extends StatelessWidget {
  const QrView({super.key, required this.data, this.size = 220});
  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    QrCode? qr;
    try {
      qr = data.isEmpty ? null : QrCode.encode(data, ecc: QrEcc.medium);
    } catch (_) {
      qr = null;
    }
    if (qr == null) {
      return SizedBox(width: size, height: size, child: const Center(child: CircularProgressIndicator()));
    }
    return Semantics(
      label: 'QR code to scan with your phone',
      child: Container(
        padding: const EdgeInsets.all(10),
        color: Colors.white,
        child: CustomPaint(size: Size.square(size), painter: _QrPainter(qr)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.qr);
  final QrCode qr;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / qr.size;
    final ink = Paint()..color = Colors.black;
    for (var y = 0; y < qr.size; y++) {
      for (var x = 0; x < qr.size; x++) {
        if (qr.dark(x, y)) canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + .5, cell + .5), ink);
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.qr != qr;
}

/// A short label for an account state.
String loginStateLabel(MessengerLogin l) => switch (l.state) {
      'CONNECTED' => 'Connected',
      'CONNECTING' => 'Connecting…',
      'TRANSIENT_DISCONNECT' => 'Reconnecting…',
      'BAD_CREDENTIALS' => 'Sign in again',
      'LOGGED_OUT' => 'Signed out',
      '' => 'Unknown',
      _ => l.state.toLowerCase().replaceAll('_', ' '),
    };
