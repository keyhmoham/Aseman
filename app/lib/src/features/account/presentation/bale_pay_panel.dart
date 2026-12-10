import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/messenger_gateway.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/bale_pay.dart';
import '../../../data/models/messenger.dart' show GatewayException;
import '../../../shared/widgets/overlay_panels.dart';
import '../../../shared/widgets/panel_header.dart';
import '../../../shared/widgets/panel_scaffold.dart';
import '../../../shared/widgets/sky_ui.dart';

/// Opens the Bale checkout. [onCredited] runs once the credits are in the
/// wallet, so the wallet behind it can reload.
Future<void> showBalePayPanel(
  BuildContext context, {
  required MessengerApi api,
  required BalePayInfo info,
  VoidCallback? onCredited,
}) => showFloatingPanel(
  context,
  BalePayPanel(api: api, info: info, onCredited: onCredited),
  maxWidth: 560,
);

/// Opens [uri] in Bale. Only a web link is ever opened: the address comes from
/// the server, and a wallet screen has no business launching anything else.
Future<bool> launchBaleLink(Uri uri) async {
  if (uri.scheme != 'https') return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Buy credits with Bale: choose a pack, send the one-time code to the bot, pay
/// the invoice in Bale, and watch the payment until the credits arrive.
///
/// Nothing here decides a price or a credit: the packs and their prices come
/// from the server, the bot checks the amount again before Bale takes money,
/// and the wallet is only credited by the server.
class BalePayPanel extends StatefulWidget {
  const BalePayPanel({
    super.key,
    required this.api,
    required this.info,
    this.onCredited,
    this.launch = launchBaleLink,
    this.pollEvery = const Duration(seconds: 3),
  });

  final MessengerApi api;
  final BalePayInfo info;
  final VoidCallback? onCredited;

  /// How a link is opened (replaced in tests).
  final Future<bool> Function(Uri uri) launch;
  final Duration pollEvery;

  @override
  State<BalePayPanel> createState() => _BalePayPanelState();
}

class _BalePayPanelState extends State<BalePayPanel> {
  BalePack? _choosing;
  BaleCheckout? _checkout;
  BalePayStatus _status = BalePayStatus.pending;
  String? _error;
  Timer? _timer;
  var _polling = false;
  var _pollFailures = 0;
  var _notified = false;
  var _opened = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _start(BalePack pack) async {
    if (_choosing != null) return;
    setState(() {
      _choosing = pack;
      _error = null;
    });
    try {
      final c = await widget.api.balePayCheckout(pack.id);
      if (!mounted) return;
      setState(() {
        _checkout = c;
        _status = c.payment.status;
        _choosing = null;
      });
      _timer = Timer.periodic(widget.pollEvery, (_) => _poll());
      await _open();
    } on GatewayException catch (e) {
      if (!mounted) return;
      setState(() {
        _choosing = null;
        _error = switch (e.code) {
          'rate_limited' => 'Too many attempts. Wait a minute and try again.',
          'payments_disabled' => 'Bale payments are turned off on this server.',
          _ => e.message,
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _choosing = null;
        _error = 'Could not start the payment. Check your connection and try again.';
      });
    }
  }

  Future<void> _poll() async {
    final c = _checkout;
    if (c == null || _polling || _status.isFinal) return;
    _polling = true;
    try {
      final p = await widget.api.balePayStatus(c.payment.id);
      if (!mounted) return;
      _pollFailures = 0;
      if (p.status != _status || _error != null) {
        setState(() {
          _status = p.status;
          _error = null;
        });
      }
      if (_status.isFinal) {
        _timer?.cancel();
        if (_status == BalePayStatus.credited && !_notified) {
          _notified = true;
          widget.onCredited?.call();
        }
      }
    } on GatewayException catch (e) {
      if (!mounted) return;
      // The payment is gone (or is not this person's): there is nothing to wait for.
      if (e.status == 404) {
        _timer?.cancel();
        setState(() => _error = 'This payment could not be found. Start again.');
      } else {
        _failed();
      }
    } catch (_) {
      if (mounted) _failed();
    } finally {
      _polling = false;
    }
  }

  /// A lost poll is not a lost payment: keep asking, and say so after a few misses.
  void _failed() {
    _pollFailures++;
    if (_pollFailures == 3) {
      setState(() => _error = 'Cannot reach the server. Still trying; a payment you already made is safe.');
    }
  }

  Future<void> _open() async {
    final c = _checkout;
    if (c == null) return;
    final uri = Uri.tryParse(c.startUrl.isNotEmpty ? c.startUrl : c.botUrl);
    final ok = uri != null && await widget.launch(uri);
    if (!mounted) return;
    setState(() => _opened = ok);
    if (!ok) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Could not open Bale. Copy the code and send it to the bot.')),
      );
    }
  }

  Future<void> _copy(String text, String what) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('$what copied')));
  }

  void _again() {
    _timer?.cancel();
    setState(() {
      _checkout = null;
      _choosing = null;
      _status = BalePayStatus.pending;
      _error = null;
      _pollFailures = 0;
      _notified = false;
      _opened = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 560;
    return PanelScaffold(
      compact: compact,
      header: PanelHeader(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Buy credits with Bale',
        subtitle: 'Pay in Bale and the credits land in your wallet',
        onClose: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [if (_checkout == null) ..._packs(context) else ..._progress(context, _checkout!)],
      ),
    );
  }

  // ----------------------------------------------------------------- packs

  List<Widget> _packs(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return [
      const EyebrowLabel('Choose a pack'),
      const SizedBox(height: AppSpacing.sm),
      QuietList(
        children: [
          for (final p in widget.info.packs)
            QuietTile(
              icon: Icons.add_card_rounded,
              label: '${groupDigits(p.credits)} credits',
              subtitle: '${groupDigits(p.priceToman)} toman',
              trailing: _choosing?.id == p.id
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _choosing == null ? () => _start(p) : null,
            ),
        ],
      ),
      if (_error != null) ...[
        const SizedBox(height: AppSpacing.sm),
        _Notice(_error!, error: true),
      ],
      const SizedBox(height: AppSpacing.md),
      Text(
        'You will be taken to the ${widget.info.bot.isEmpty ? 'Bale bot' : '@${widget.info.bot}'} chat in Bale to pay. '
        'Prices are set by the server.',
        style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.4),
      ),
    ];
  }

  // -------------------------------------------------------------- progress

  List<Widget> _progress(BuildContext context, BaleCheckout c) {
    final scheme = Theme.of(context).colorScheme;
    final p = c.payment;
    final done = _status == BalePayStatus.credited;
    final expired = _status == BalePayStatus.expired;
    final waiting = !done && !expired;

    final (IconData icon, String title, String line, Color color) = switch (_status) {
      BalePayStatus.pending => (
        Icons.send_rounded,
        'Open the bot in Bale',
        'Send the code below to the bot. It then sends you the invoice.',
        scheme.primary,
      ),
      BalePayStatus.invoiced => (
        Icons.receipt_long_rounded,
        'Pay the invoice in Bale',
        'The bot sent you an invoice for ${groupDigits(p.priceToman)} toman. Pay it there.',
        scheme.primary,
      ),
      BalePayStatus.paid => (
        Icons.hourglass_top_rounded,
        'Payment received',
        'Adding your credits. This takes a moment.',
        scheme.primary,
      ),
      BalePayStatus.credited => (
        Icons.check_circle_rounded,
        '${groupDigits(p.credits)} credits added',
        'They are in your wallet now.',
        AppColors.successOf(context),
      ),
      BalePayStatus.expired => (
        Icons.timer_off_outlined,
        'This payment expired',
        'Nothing was charged. Start again to get a new code.',
        scheme.error,
      ),
    };

    return [
      SoftCard(
        wash: true,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(line, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35)),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    '${groupDigits(p.credits)} credits · ${groupDigits(p.priceToman)} toman',
                    style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (waiting) const Padding(
              padding: EdgeInsets.only(top: 4),
              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          ],
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: AppSpacing.sm),
        _Notice(_error!, error: true),
      ],
      if (_status == BalePayStatus.pending) ...[
        const SizedBox(height: AppSpacing.md),
        const EyebrowLabel('Your code'),
        const SizedBox(height: AppSpacing.xs + 2),
        SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm + 2),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(
                  c.code,
                  key: const Key('bale-code'),
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 3, fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ),
              IconButton(
                tooltip: 'Copy code',
                onPressed: () => _copy(c.code, 'Code'),
                icon: const Icon(Icons.copy_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Text(
          'One-time code. ${p.expiresAt == null ? '' : 'Valid until ${_clock(p.expiresAt!)}. '}'
          'Only send it to ${c.bot.isEmpty ? 'the bot' : '@${c.bot}'}.',
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.4),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          key: const Key('bale-open'),
          onPressed: _open,
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: Text(_opened ? 'Open Bale again' : 'Open Bale'),
        ),
        if (c.botUrl.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs + 2),
          OutlinedButton.icon(
            onPressed: () => _copy(c.botUrl, 'Link'),
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text('Copy bot link'),
          ),
        ],
      ],
      if (done || expired) ...[
        const SizedBox(height: AppSpacing.md),
        if (done)
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))
        else ...[
          FilledButton(onPressed: _again, child: const Text('Start again')),
        ],
      ] else ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          'You can close this: once Bale confirms the payment the credits are added to your wallet on their own.',
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.4),
        ),
      ],
    ];
  }
}

String _clock(DateTime t) {
  final l = t.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = error ? scheme.error : scheme.primary;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(error ? Icons.error_outline_rounded : Icons.info_outline_rounded, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
        ],
      ),
    );
  }
}
