import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/features/bridges/login_flow_sheet.dart';
import 'package:aseman/src/features/bridges/platform_traits.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

LoginStep step(String type, {String id = 's1', String process = 'p1', List<LoginField> fields = const [], LoginDisplay? display, String instructions = '', LoginCookies? cookies}) =>
    LoginStep(processId: process, stepId: id, type: type, fields: fields, display: display, instructions: instructions, cookies: cookies);

// What the real mautrix-gmessages bridge asks for (see the gateway's golden files).
const googleCookies = LoginCookies(
  url: 'https://accounts.google.com/AccountChooser?continue=https://messages.google.com/web/config',
  fields: [
    CookieField(id: 'SID', required: true, sources: [CookieSource(type: 'cookie', name: 'SID', cookieDomain: '.google.com')]),
    CookieField(id: 'HSID', required: true, sources: [CookieSource(type: 'cookie', name: 'HSID', cookieDomain: '.google.com')]),
  ],
);

const phone = LoginField(id: 'phone', type: 'phone_number', name: 'Phone number', pattern: r'^\+\d{6,15}$');
const code = LoginField(id: 'code', type: '2fa_code', name: 'Code');
const pw = LoginField(id: 'password', type: 'password', name: 'Password');

MessengerPlatform platform(String id, {List<LoginFlow>? flows}) =>
    MessengerPlatform(id: id, name: id[0].toUpperCase() + id.substring(1), state: 'up', support: 'supported', flows: flows ?? const [LoginFlow(id: 'default', name: 'Default')]);

void main() {
  late FakeMessengerApi api;
  bool? result;

  Future<void> show(WidgetTester tester, MessengerPlatform p) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    result = null;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => result = await showLoginFlow(context, api, p),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  setUp(() => api = FakeMessengerApi());

  testWidgets('a phone-and-code login: each step is sent as typed and the sheet closes connected', (tester) async {
    api.steps.addAll([step('user_input', fields: const [phone]), step('user_input', id: 's2', fields: const [code]), step('complete')]);
    await show(tester, platform('telegram'));
    expect(api.loginCalls, ['start:telegram:default']);

    await tester.enterText(find.byType(TextFormField), '+15551234567');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(api.loginCalls.last, 'step:s1:user_input:phone=+15551234567');

    await tester.enterText(find.byType(TextFormField), '12345');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(api.loginCalls.last, 'step:s2:user_input:code=12345');
    expect(result, isTrue);
    expect(find.text('Connect Telegram'), findsNothing);
    expect(api.cancelled, isEmpty, reason: 'a finished login is not cancelled');
  });

  testWidgets('a field the bridge says is malformed is stopped before it is sent', (tester) async {
    api.steps.add(step('user_input', fields: const [phone]));
    await show(tester, platform('telegram'));
    await tester.enterText(find.byType(TextFormField), 'not a number');
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Not in the expected format'), findsOneWidget);
    expect(api.loginCalls, ['start:telegram:default']);

    await tester.enterText(find.byType(TextFormField), '');
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Required'), findsOneWidget);
    expect(api.loginCalls, hasLength(1));
    // Leave the sheet the way a person does, so nothing is left running.
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('password fields are hidden as they are typed', (tester) async {
    api.steps.add(step('user_input', fields: const [pw]));
    await show(tester, platform('bluesky'));
    final field = tester.widget<TextField>(find.descendant(of: find.byType(TextFormField), matching: find.byType(TextField)));
    expect(field.obscureText, isTrue);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a QR step shows the code, then asks the bridge to wait, and ends connected', (tester) async {
    api.steps.addAll([
      step('display_and_wait', display: const LoginDisplay(kind: 'qr', data: '2@abcdefg,hijklmn,opqrstu')),
      step('complete'),
    ]);
    await show(tester, platform('whatsapp', flows: const [LoginFlow(id: 'qr', name: 'QR')]));
    expect(api.loginCalls, ['start:whatsapp:qr', 'step:s1:display_and_wait:']);
    expect(result, isTrue);
  });

  testWidgets('while a QR code is on screen it is drawn, and Cancel tells the bridge to stop', (tester) async {
    // The second call never answers in this test: the person is looking at the QR code.
    api.steps.add(step('display_and_wait', display: const LoginDisplay(kind: 'qr', data: '2@abc')));
    await tester.runAsync(() async {});
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => Scaffold(body: TextButton(onPressed: () async => result = await showLoginFlow(context, api, platform('whatsapp')), child: const Text('open')))),
    ));
    await tester.tap(find.text('open'));
    await tester.pump(); // the spinner of "waiting" never settles, so settle by hand
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(QrView), findsOneWidget);
    expect(find.text('Waiting for you…'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(api.cancelled, ['p1'], reason: 'once, not once for the button and again for closing the sheet');
    expect(result, isFalse);
  });

  testWidgets('a bridge error is shown in words, with its code, and Try again starts over', (tester) async {
    api.steps.addAll([
      const GatewayException('FI.MAU.PHONE_INVALID', 'That phone number is not valid.', status: 400, source: 'bridge'),
      step('user_input', fields: const [phone]),
    ]);
    await show(tester, platform('telegram'));
    expect(find.text('That phone number is not valid.'), findsOneWidget);
    expect(find.text('FI.MAU.PHONE_INVALID'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(api.loginCalls, ['start:telegram:default', 'start:telegram:default']);
    expect(find.text('Phone number'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a platform with several ways to connect lets the person choose', (tester) async {
    api.steps.add(step('user_input', fields: const [code]));
    await show(tester, platform('gmessages', flows: const [LoginFlow(id: 'qr', name: 'Scan a QR code'), LoginFlow(id: 'google', name: 'Sign in with Google')]));
    expect(api.loginCalls, isEmpty, reason: 'nothing starts until a way is chosen');
    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(api.loginCalls, ['start:gmessages:google']);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a web-page sign-in step (Google Messages) is a working step: instructions, the page, a place to paste', (tester) async {
    api.steps.addAll([
      step('cookies', id: 'fi.mau.gmessages.google_account', cookies: googleCookies),
      step('display_and_wait', id: 'fi.mau.gmessages.emoji', display: const LoginDisplay(kind: 'emoji', data: '😀')),
      step('complete', id: 'fi.mau.gmessages.complete'),
    ]);
    await show(tester, platform('gmessages', flows: const [LoginFlow(id: 'google', name: 'Google Account')]));
    expect(find.textContaining('signs in on its own web page'), findsOneWidget);
    expect(find.byKey(const ValueKey('open-signin-page')), findsOneWidget);
    expect(find.textContaining('SID, HSID'), findsOneWidget, reason: 'the values it needs are named');
    expect(find.textContaining('not supported'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('cookie-paste')), "curl 'https://messages.google.com/web/config' -H 'cookie: SID=a; HSID=b'");
    await tester.tap(find.byKey(const ValueKey('cookie-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(api.loginCalls[1], startsWith('step:fi.mau.gmessages.google_account:cookies:'));
    expect(api.loginCalls[1], contains("paste=curl 'https://messages.google.com/web/config'"));
    // The next step (tap the emoji on the phone) is drawn and then the login finishes.
    await tester.pump(const Duration(milliseconds: 400));
    expect(result, isTrue);
  });

  testWidgets('what was pasted is wrong: the reason is shown in place, and the person tries again on the same step', (tester) async {
    api.steps.addAll([
      step('cookies', id: 'fi.mau.gmessages.google_account', cookies: googleCookies),
      const GatewayException('bad_input', 'Some values are missing: HSID, SID.', status: 400),
      step('complete', id: 'fi.mau.gmessages.complete'),
    ]);
    await show(tester, platform('gmessages', flows: const [LoginFlow(id: 'google', name: 'Google Account')]));
    await tester.enterText(find.byKey(const ValueKey('cookie-paste')), '{"nope": 1}');
    await tester.tap(find.byKey(const ValueKey('cookie-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Some values are missing: HSID, SID.'), findsOneWidget);
    expect(api.cancelled, isEmpty, reason: 'the login is still going: nothing to start over');
    expect(find.byKey(const ValueKey('cookie-paste')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('cookie-paste')), '{"SID":"a","HSID":"b"}');
    await tester.tap(find.byKey(const ValueKey('cookie-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(result, isTrue);
  });

  testWidgets('a step kind the app cannot draw says so instead of failing', (tester) async {
    api.steps.add(step('webauthn', id: 's9', process: 'p2'));
    await show(tester, platform('whatsapp'));
    expect(find.textContaining('(webauthn) is not supported'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
  });

  group('PlatformTraits', () {
    // Every network the gateway's registry can list (gateway/internal/platform/*.go).
    const gatewayIds = [
      'bluesky', 'discord', 'facebook', 'gmessages', 'googlechat', 'gvoice', 'imessage', 'instagram', //
      'irc', 'linkedin', 'signal', 'slack', 'telegram', 'twitter', 'whatsapp', 'zulip',
    ];
    test('the client knows every network the gateway can list', () {
      for (final id in gatewayIds) {
        expect(PlatformTraits.known, contains(id), reason: 'no presenter for $id');
      }
    });

    test('an unknown network still gets a usable generic presenter', () {
      final t = PlatformTraits.of('some-new-bridge');
      expect(t.short, isNotEmpty);
    });
  });
}
