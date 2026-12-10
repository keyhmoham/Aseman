import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import 'platform_traits.dart';

/// The small badge on a chat's avatar that says which messenger it is on. It sits
/// in a ring of the surface colour so it reads on any theme and any avatar.
class NetworkMark extends StatelessWidget {
  const NetworkMark({super.key, required this.network, this.size = 16});
  final String network;
  final double size;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return Semantics(
      label: _nameOf(network),
      child: Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(color: surface, shape: BoxShape.circle),
        child: PlatformBadge(platform: network, size: size),
      ),
    );
  }
}

/// The name people know a network by (for labels), from its id.
String _nameOf(String id) => switch (id) {
      'whatsapp' => 'WhatsApp',
      'telegram' => 'Telegram',
      'signal' => 'Signal',
      'facebook' => appL10n.messenger,
      'instagram' => 'Instagram',
      'gmessages' => 'Google Messages',
      'discord' => 'Discord',
      'slack' => 'Slack',
      'twitter' => 'X',
      'linkedin' => 'LinkedIn',
      'gvoice' => appL10n.googleVoice,
      'bluesky' => 'Bluesky',
      'zulip' => 'Zulip',
      'irc' => 'IRC',
      _ => id.isEmpty ? appL10n.messenger : '${id[0].toUpperCase()}${id.substring(1)}',
    };

String networkName(String id) => _nameOf(id);
