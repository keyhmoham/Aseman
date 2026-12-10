/// What the gateway says about paying for credits through Bale (see
/// `docs/bale-payments.md`). Prices are decided by the server; the app only
/// shows them and sends back the id of the pack a person chose.
library;

/// One credit pack on offer.
class BalePack {
  const BalePack({required this.id, required this.credits, required this.priceToman});

  /// What the app sends back to check out (`pack_id`).
  final String id;
  final int credits;
  final int priceToman;

  factory BalePack.fromJson(Map<String, dynamic> j) => BalePack(
        id: '${j['id'] ?? ''}',
        credits: _int(j['credits']),
        priceToman: _int(j['price_toman']),
      );
}

/// Whether this server takes Bale payments, and what it sells.
class BalePayInfo {
  const BalePayInfo({required this.enabled, this.bot = '', this.packs = const []});

  /// A server without Bale payments (or without a gateway at all).
  static const off = BalePayInfo(enabled: false);

  final bool enabled;

  /// The bot's username, without the `@`.
  final String bot;
  final List<BalePack> packs;

  /// Worth showing a person: on, and with something to buy.
  bool get canBuy => enabled && packs.isNotEmpty;

  factory BalePayInfo.fromJson(Map<String, dynamic> j) => BalePayInfo(
        enabled: j['enabled'] == true,
        bot: '${j['bot'] ?? ''}',
        packs: [for (final p in (j['packs'] as List? ?? const [])) if (p is Map) BalePack.fromJson(p.cast())],
      );
}

/// Where a payment stands. Only [credited] and [expired] are final.
enum BalePayStatus {
  /// Created; the person has not yet sent the code to the bot.
  pending,

  /// The bot has sent the invoice; waiting for the person to pay it in Bale.
  invoiced,

  /// Bale took the money; the credits are on their way.
  paid,

  /// The credits are in the wallet.
  credited,

  /// Nobody paid before it ran out.
  expired;

  bool get isFinal => this == credited || this == expired;

  /// An unknown word from a newer server is treated as still in progress.
  static BalePayStatus parse(Object? v) {
    for (final s in values) {
      if (s.name == '$v') return s;
    }
    return pending;
  }
}

/// One payment, as `checkout` and `status` describe it.
class BalePayment {
  const BalePayment({
    required this.id,
    required this.status,
    required this.credits,
    required this.priceToman,
    this.expiresAt,
  });

  final String id;
  final BalePayStatus status;
  final int credits;
  final int priceToman;
  final DateTime? expiresAt;

  factory BalePayment.fromJson(Map<String, dynamic> j) => BalePayment(
        id: '${j['id'] ?? ''}',
        status: BalePayStatus.parse(j['status']),
        credits: _int(j['credits']),
        priceToman: _int(j['price_toman']),
        expiresAt: DateTime.tryParse('${j['expires_at'] ?? ''}'),
      );
}

/// A started payment: what the person has to do next.
class BaleCheckout {
  const BaleCheckout({required this.payment, required this.code, required this.bot, required this.botUrl, required this.startUrl});

  final BalePayment payment;

  /// The one-time code that ties the Bale chat to this payment (`ABCD-2345`).
  final String code;
  final String bot;

  /// The bot's chat, to open by hand if [startUrl] does not work.
  final String botUrl;

  /// The bot's chat with the code already filled in.
  final String startUrl;

  factory BaleCheckout.fromJson(Map<String, dynamic> j) => BaleCheckout(
        payment: BalePayment.fromJson(((j['payment'] as Map?) ?? const {}).cast()),
        code: '${j['code'] ?? ''}',
        bot: '${j['bot'] ?? ''}',
        botUrl: '${j['bot_url'] ?? ''}',
        startUrl: '${j['start_url'] ?? ''}',
      );
}

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

/// 1250000 → `1,250,000`.
String groupDigits(int n) {
  final s = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}
