import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/messenger_gateway.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/messenger.dart';
import '../../rooms/presentation/widgets/audio_bubble.dart';
import '../../rooms/presentation/widgets/video_bubble.dart';
import '../plugins/plugin_contract.dart';

bool get _audioSupported {
  if (kIsWeb) return true;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows;
}

String humanSize(int b) {
  if (b <= 0) return '';
  if (b >= 1 << 30) return '${(b / (1 << 30)).toStringAsFixed(1)} GB';
  if (b >= 1 << 20) return '${(b / (1 << 20)).toStringAsFixed(1)} MB';
  return '${(b / 1024).ceil()} KB';
}

String durationLabel(int ms) {
  final s = (ms / 1000).round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// A message's file, photo, video, voice note or sticker, as the bubble draws it. The file
/// is fetched through the gateway with a short-lived token the gateway adds to the address.
class MessageMediaView extends StatefulWidget {
  const MessageMediaView({super.key, required this.message, required this.api, required this.foreground, this.hint});
  final BridgedMessage message;
  final MessengerApi api;
  final Color foreground;
  final PluginMediaHint? hint;

  @override
  State<MessageMediaView> createState() => _MessageMediaViewState();
}

class _MessageMediaViewState extends State<MessageMediaView> {
  late Future<String> _url = widget.api.mediaUrl(widget.message.media!.url);
  bool _revealed = false;

  @override
  void didUpdateWidget(MessageMediaView old) {
    super.didUpdateWidget(old);
    if (old.message.media?.url != widget.message.media?.url) _url = widget.api.mediaUrl(widget.message.media!.url);
  }

  static const _maxW = 260.0;

  Size _size(BridgedMedia m, {double max = _maxW}) {
    if (m.width > 0 && m.height > 0) {
      final w = m.width.toDouble().clamp(120.0, max);
      final h = (w * m.height / m.width).clamp(80.0, 340.0);
      return Size(w, h);
    }
    return const Size(_maxW, 180);
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final m = msg.media!;
    final scheme = Theme.of(context).colorScheme;
    final isImage = (m.mime.startsWith('image/') && m.mime != 'image/svg+xml') || msg.kind == 'sticker' || msg.kind == 'image';
    if (isImage) return _image(context, m, sticker: msg.kind == 'sticker');
    if (msg.kind == 'audio' || m.mime.startsWith('audio/')) return _audio(context, m);
    if (msg.kind == 'video' || m.mime.startsWith('video/')) return _video(context, m);
    return _file(context, m, scheme);
  }

  Widget _image(BuildContext context, BridgedMedia m, {required bool sticker}) {
    final scheme = Theme.of(context).colorScheme;
    final size = sticker ? Size(m.width > 0 ? m.width.toDouble().clamp(80.0, 180.0) : 160.0, m.height > 0 ? m.height.toDouble().clamp(80.0, 180.0) : 160.0) : _size(m);
    final spoiler = (widget.hint?.spoiler ?? false) && !_revealed;
    return FutureBuilder<String>(
      future: _url,
      builder: (context, snap) {
        Widget child;
        if (snap.hasError) {
          child = _placeholder(scheme, Icons.broken_image_outlined, context.l10n.couldNotLoad);
        } else if (!snap.hasData) {
          child = _placeholder(scheme, null, '');
        } else {
          final url = snap.data!;
          Widget img = Image.network(
            url,
            width: size.width,
            height: size.height,
            fit: sticker ? BoxFit.contain : BoxFit.cover,
            gaplessPlayback: true,
            loadingBuilder: (c, w, p) => p == null ? w : _placeholder(scheme, null, ''),
            errorBuilder: (c, e, s) => _placeholder(scheme, Icons.broken_image_outlined, context.l10n.couldNotLoad),
          );
          if (spoiler) img = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22), child: img);
          child = GestureDetector(
            key: ValueKey('image-${widget.message.id}'),
            onTap: spoiler ? () => setState(() => _revealed = true) : () => _open(context, url, m),
            child: Stack(alignment: Alignment.center, children: [
              img,
              if (spoiler) _Pill(icon: Icons.visibility_off_rounded, label: context.l10n.spoilerTapToShow),
            ]),
          );
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(sticker ? 0 : AppSpacing.sm),
          child: SizedBox(width: size.width, height: size.height, child: child),
        );
      },
    );
  }

  Widget _placeholder(ColorScheme s, IconData? icon, String text) => Container(
        color: s.surfaceContainerHighest,
        alignment: Alignment.center,
        child: icon == null
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
            : Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: s.onSurfaceVariant), if (text.isNotEmpty) Text(text, style: TextStyle(color: s.onSurfaceVariant, fontSize: 11))]),
      );

  Widget _audio(BuildContext context, BridgedMedia m) {
    final label = m.durationMs > 0 ? durationLabel(m.durationMs) : humanSize(m.size);
    if (!_audioSupported) return _file(context, m, Theme.of(context).colorScheme);
    return FutureBuilder<String>(
      future: _url,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox(width: 190, height: 44, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))));
        return AudioBubble(
          url: snap.data!,
          headers: const {},
          mime: m.mime,
          durationLabel: label,
          mine: widget.message.sender.me,
          voice: m.voice,
          seed: widget.message.id,
        );
      },
    );
  }

  Widget _video(BuildContext context, BridgedMedia m) {
    final round = widget.hint?.circle ?? false;
    final size = _size(m, max: round ? 200 : _maxW);
    return FutureBuilder<String>(
      future: _url,
      builder: (context, snap) {
        if (!snap.hasData) return SizedBox(width: size.width, height: size.height, child: const Center(child: CircularProgressIndicator(strokeWidth: 2)));
        final player = VideoBubble(url: snap.data!, headers: const {}, mine: widget.message.sender.me, width: size.width, radius: round ? 999 : AppSpacing.sm);
        return round ? ClipOval(child: SizedBox(width: size.width, height: size.width, child: player)) : player;
      },
    );
  }

  Widget _file(BuildContext context, BridgedMedia m, ColorScheme scheme) {
    final fg = widget.foreground;
    final name = m.name.isEmpty ? context.l10n.file : m.name;
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : '';
    return InkWell(
      key: ValueKey('file-${widget.message.id}'),
      borderRadius: BorderRadius.circular(AppSpacing.sm),
      onTap: () async {
        final url = await _url;
        final uri = Uri.tryParse(url);
        if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: fg.withValues(alpha: .12), borderRadius: BorderRadius.circular(AppSpacing.xs + 2)),
              alignment: Alignment.center,
              child: ext.isEmpty || ext.length > 4 ? Icon(Icons.insert_drive_file_rounded, color: fg, size: 22) : Text(ext, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                if (m.size > 0) Text(humanSize(m.size), style: TextStyle(color: fg.withValues(alpha: .65), fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _open(BuildContext context, String url, BridgedMedia m) {
    Navigator.of(context).push(PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black87,
      pageBuilder: (_, __, ___) => ImageViewer(url: url, title: m.name),
      transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
    ));
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ]),
      );
}

/// A photo full screen: pinch to zoom, tap or swipe away.
class ImageViewer extends StatelessWidget {
  const ImageViewer({super.key, required this.url, this.title = ''});
  final String url;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0, title: Text(title, style: const TextStyle(fontSize: 14)), leading: IconButton(tooltip: context.l10n.close, icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(context).pop())),
        body: Dismissible(
          key: const ValueKey('viewer'),
          direction: DismissDirection.vertical,
          onDismissed: (_) => Navigator.of(context).pop(),
          child: Center(
            child: InteractiveViewer(
              maxScale: 6,
              child: Image.network(url, fit: BoxFit.contain, errorBuilder: (c, e, s) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48)),
            ),
          ),
        ),
      );
}
