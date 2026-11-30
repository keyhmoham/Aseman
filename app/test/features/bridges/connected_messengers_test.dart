import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:aseman/src/features/bridges/connected_messengers_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('an unreachable gateway says so, and Try again finds it once it is up (no app restart)', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeMessengerApi()..isAvailable = false;
    final repo = MessengerRepository(api);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: MessengersPanel(repo: repo, api: api)))));
    await tester.pumpAndSettle();
    expect(find.text('The messenger gateway on this server did not answer.'), findsOneWidget);
    expect(find.textContaining('ASEMAN_BRIDGES'), findsOneWidget);

    api.isAvailable = true;
    api.platformList = const [MessengerPlatform(id: 'whatsapp', name: 'WhatsApp', state: 'up', support: 'supported', flows: [LoginFlow(id: 'qr', name: 'QR')])];
    await tester.tap(find.byKey(const ValueKey('retry-gateway')));
    await tester.pumpAndSettle();
    expect(repo.available, isTrue);
    expect(find.text('The messenger gateway on this server did not answer.'), findsNothing);
    expect(find.text('WhatsApp'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    repo.dispose();
  });
}
