import 'dart:convert';

import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/core/network/session_store.dart';
import 'package:aseman/src/data/models/bale_pay.dart';
import 'package:aseman/src/data/models/messenger.dart' show GatewayException;
import 'package:aseman/src/features/account/presentation/account_hub_content.dart';
import 'package:aseman/src/features/account/presentation/account_panel.dart';
import 'package:aseman/src/features/account/presentation/bale_pay_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../bridges/fakes.dart';
import '../bridges/themed.dart';

http.Response json(int status, Object body) => http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

const packs = [
  BalePack(id: 'p500', credits: 500, priceToman: 50000),
  BalePack(id: 'p1000', credits: 1000, priceToman: 95000),
];
const onSale = BalePayInfo(enabled: true, bot: 'asemanbot', packs: packs);

MessengerGateway gateway(Future<http.Response> Function(http.Request) handler) {
  final session = Session(accountId: '0000000000000001abcdefabcdefabcd', handle: 'ada', token: 'bearer', privateKey: '00' * 64, publicKey: '00' * 32);
  return MessengerGateway(
    baseUrl: 'http://x',
    session: () => session,
    client: MockClient((req) async {
      if (req.url.path.endsWith('/session')) {
        return json(200, {'token': 'gw', 'expires_at': DateTime.now().add(const Duration(hours: 1)).toUtc().toIso8601String()});
      }
      return handler(req);
    }),
  );
}

void main() {
  group('the gateway client', () {
    test('reads what the server sells', () async {
      final gw = await _signedIn((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/_aseman/v1/payments/bale');
        return json(200, {
          'enabled': true,
          'currency': 'IRT',
          'bot': 'asemanbot',
          'packs': [
            {'id': 'p500', 'credits': 500, 'price_toman': 50000},
          ],
        });
      });
      final info = await gw.balePayInfo();
      expect(info.canBuy, isTrue);
      expect(info.bot, 'asemanbot');
      expect(info.packs.single.priceToman, 50000);
    });

    test('a server without Bale payments (or without a gateway) offers nothing and does not throw', () async {
      for (final answer in [
        json(200, {'enabled': false, 'packs': <Object>[]}),
        json(404, {'error': {'code': 'not_found', 'message': 'nope'}}),
        json(503, {'error': {'code': 'payments_disabled', 'message': 'off'}}),
      ]) {
        final gw = await _signedIn((_) async => answer);
        expect((await gw.balePayInfo()).canBuy, isFalse);
      }
    });

    test('checkout sends the pack id and nothing else (the server decides the price)', () async {
      late Map<String, dynamic> body;
      final gw = await _signedIn((req) async {
        expect(req.method, 'POST');
        expect(req.url.path, '/_aseman/v1/payments/bale/checkout');
        body = (jsonDecode(req.body) as Map).cast();
        return json(201, {
          'payment': {'id': 'pay1', 'status': 'pending', 'credits': 500, 'price_toman': 50000, 'expires_at': '2030-01-01T00:00:00Z'},
          'code': 'ABCD-2345',
          'bot': 'asemanbot',
          'bot_url': 'https://ble.ir/asemanbot',
          'start_url': 'https://ble.ir/asemanbot?start=ABCD2345',
        });
      });
      final c = await gw.balePayCheckout('p500');
      expect(body, {'pack_id': 'p500'});
      expect(c.code, 'ABCD-2345');
      expect(c.payment.status, BalePayStatus.pending);
      expect(c.startUrl, startsWith('https://ble.ir/'));
    });

    test('status reads the payment and treats a word it does not know as still in progress', () async {
      final gw = await _signedIn((req) async {
        expect(req.url.path, '/_aseman/v1/payments/bale/pay%201');
        return json(200, {'id': 'pay 1', 'status': 'something_new', 'credits': 500, 'price_toman': 50000});
      });
      final p = await gw.balePayStatus('pay 1');
      expect(p.status, BalePayStatus.pending);
      expect(p.status.isFinal, isFalse);
      expect(BalePayStatus.parse('credited').isFinal, isTrue);
      expect(BalePayStatus.parse('expired').isFinal, isTrue);
    });

    test('only a web link is ever opened', () async {
      expect(await launchBaleLink(Uri.parse('javascript:alert(1)')), isFalse);
      expect(await launchBaleLink(Uri.parse('file:///etc/passwd')), isFalse);
      expect(await launchBaleLink(Uri.parse('intent://x#Intent;end')), isFalse);
    });

    test('digits are grouped', () {
      expect(groupDigits(0), '0');
      expect(groupDigits(950), '950');
      expect(groupDigits(50000), '50,000');
      expect(groupDigits(1250000), '1,250,000');
    });
  });

  group('the checkout panel', () {
    Future<void> host(WidgetTester t, FakeMessengerApi api, {VoidCallback? onCredited, Future<bool> Function(Uri)? launch}) async {
      await t.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(themedHost(
        themePacks.first,
        false,
        BalePayPanel(api: api, info: api.baleInfo, onCredited: onCredited, launch: launch ?? (_) async => true, pollEvery: const Duration(milliseconds: 50)),
      ));
      await t.pump();
    }

    testWidgets('shows the packs with the server prices', (t) async {
      final api = FakeMessengerApi()..baleInfo = onSale;
      await host(t, api);
      expect(find.text('500 credits'), findsOneWidget);
      expect(find.text('50,000 toman'), findsOneWidget);
      expect(find.text('1,000 credits'), findsOneWidget);
      expect(find.text('95,000 toman'), findsOneWidget);
    });

    testWidgets('a pack starts a payment, opens Bale with the code, and the wallet is told once it is credited', (t) async {
      final api = FakeMessengerApi()
        ..baleInfo = onSale
        ..baleStatuses.addAll([BalePayStatus.pending, BalePayStatus.invoiced, BalePayStatus.paid, BalePayStatus.credited]);
      var credited = 0;
      final opened = <Uri>[];
      await host(t, api, onCredited: () => credited++, launch: (u) async {
        opened.add(u);
        return true;
      });

      await t.tap(find.text('500 credits'));
      await t.pump();
      await t.pump();
      expect(api.baleCheckouts, ['p500']);
      expect(opened.single.toString(), 'https://ble.ir/asemanbot?start=ABCD2345');
      expect(find.byKey(const Key('bale-code')), findsOneWidget);
      expect(find.text('ABCD-2345'), findsOneWidget);
      expect(find.text('Open the bot in Bale'), findsOneWidget);

      await t.pump(const Duration(milliseconds: 60));
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('Pay the invoice in Bale'), findsOneWidget);
      expect(find.byKey(const Key('bale-code')), findsNothing, reason: 'the code is not needed once the bot has the person');

      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('Payment received'), findsOneWidget);
      expect(credited, 0);

      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('500 credits added'), findsOneWidget);
      expect(credited, 1);

      // Polling stops at a final state: no further calls, no second notification.
      final calls = api.baleStatusCalls.length;
      await t.pump(const Duration(milliseconds: 500));
      expect(api.baleStatusCalls.length, calls);
      expect(credited, 1);
    });

    testWidgets('an expired payment says nothing was charged and can be started again', (t) async {
      final api = FakeMessengerApi()
        ..baleInfo = onSale
        ..baleStatuses.add(BalePayStatus.expired);
      await host(t, api);
      await t.tap(find.text('500 credits'));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('This payment expired'), findsOneWidget);
      await t.tap(find.text('Start again'));
      await t.pump();
      expect(find.text('Choose a pack'.toUpperCase()), findsOneWidget);
    });

    testWidgets('when Bale cannot be opened the code stays on screen to be copied', (t) async {
      final api = FakeMessengerApi()..baleInfo = onSale;
      await host(t, api, launch: (_) async => false);
      await t.tap(find.text('500 credits'));
      await t.pump();
      await t.pump();
      expect(find.byKey(const Key('bale-code')), findsOneWidget);
      expect(find.text('Open Bale'), findsOneWidget);
      expect(find.textContaining('Could not open Bale'), findsOneWidget);
      // Leaving the panel stops the polling (a pending timer would fail the test).
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a refused checkout is explained and the packs stay', (t) async {
      final api = FakeMessengerApi()
        ..baleInfo = onSale
        ..baleCheckoutError = const GatewayException('rate_limited', 'slow down', status: 429);
      await host(t, api);
      await t.tap(find.text('500 credits'));
      await t.pump();
      await t.pump();
      expect(find.textContaining('Too many attempts'), findsOneWidget);
      expect(find.text('1,000 credits'), findsOneWidget);
    });
  });

  group('the wallet', () {
    Widget hub(BalePayInfo info, {VoidCallback? onBale, Map<String, dynamic>? results}) => themedHost(
      themePacks.first,
      false,
      SingleChildScrollView(
        child: AccountHubContent(
          area: AccountArea.wallet,
          shrinkWrap: true,
          results: results ??
              {
                // 3,048.0041 credits, in ledger units.
                'finance.wallet_get': {'balance': 30480041, 'locked': 0},
                'finance.account': {'bought': 50000000, 'spent': 1230000, 'transactions': <Object>[]},
              },
          onAction: (_, __, ___) async {},
          onNotifications: (_) {},
          notificationsSupported: false,
          balePay: info,
          onBalePay: onBale,
        ),
      ),
    );

    testWidgets('offers Bale only when the server sells through it', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(hub(BalePayInfo.off, onBale: () {}));
      expect(find.byKey(const Key('wallet-bale-pay')), findsNothing);
      expect(find.text('Add credits'), findsOneWidget);

      await t.pumpWidget(hub(const BalePayInfo(enabled: true, bot: 'b'), onBale: () {}));
      expect(find.byKey(const Key('wallet-bale-pay')), findsNothing, reason: 'nothing to buy');

      var tapped = 0;
      await t.pumpWidget(hub(onSale, onBale: () => tapped++));
      expect(find.byKey(const Key('wallet-bale-pay')), findsOneWidget);
      expect(find.text('Add credits'), findsOneWidget, reason: 'the existing top-up stays');
      await t.tap(find.byKey(const Key('wallet-bale-pay')));
      expect(tapped, 1);
    });

    testWidgets('the header reads as a balance first, with the fraction quieter', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(hub(onSale, onBale: () {}));
      final balance = t.widget<Text>(find.byKey(const Key('wallet-balance')));
      expect(balance.textSpan!.toPlainText(), '3,048.0041');
      expect(find.text('credits'), findsWidgets);
      expect(find.text('Locked'), findsOneWidget);
      expect(find.text('Bought'), findsOneWidget);
      expect(find.text('Spent'), findsOneWidget);
    });

    testWidgets('fits a narrow phone with both buttons and a long balance', (t) async {
      await t.binding.setSurfaceSize(const Size(300, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(hub(onSale, onBale: () {}, results: {
        'finance.wallet_get': {'balance': 987654321012345, 'locked': 1},
        'finance.account': {'bought': 1, 'spent': 2, 'transactions': <Object>[]},
      }));
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('wallet-bale-pay')), findsOneWidget);
      expect(find.byKey(const Key('wallet-add-credits')), findsOneWidget);
    });

    testWidgets('an unknown balance shows a dash, not zero', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(hub(BalePayInfo.off, results: {}));
      expect(t.widget<Text>(find.byKey(const Key('wallet-balance'))).textSpan!.toPlainText(), '—');
    });
  });
}

/// A gateway whose sign-in the mock accepts without checking the proof; only the payment calls are under test.
Future<MessengerGateway> _signedIn(Future<http.Response> Function(http.Request) handler) async => gateway(handler);
