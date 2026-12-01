import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/features/bridges/bridged_chat_page.dart';
import 'package:aseman/src/features/bridges/network_mark.dart';
import 'package:aseman/src/features/messenger/presentation/messenger_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'themed.dart';

void main() {
  FakeMessengerApi withChats() => FakeMessengerApi()
    ..streaming = false
    ..platformList = const [MessengerPlatform(id: 'telegram', name: 'Telegram', state: 'up', support: 'supported', logins: [MessengerLogin(id: 'l', name: 'me', state: 'CONNECTED')])]
    ..chatList = [
      BridgedChat(id: 'dana', platform: 'telegram', title: 'Dana Whitfield', kind: 'dm', unread: 2, activityAt: DateTime(2026, 3, 5).millisecondsSinceEpoch, last: msg(r'$1', 'lunch at 1?', chat: 'dana', name: 'Dana')),
      BridgedChat(id: 'family', platform: 'whatsapp', title: 'Family', kind: 'group', activityAt: DateTime(2026, 3, 4).millisecondsSinceEpoch, last: msg(r'$2', 'photos are up', chat: 'family', name: 'Mum')),
      BridgedChat(id: 'gen', platform: 'discord', title: 'general', kind: 'channel', workspace: 'Pixel Guild', activityAt: DateTime(2026, 3, 3).millisecondsSinceEpoch),
    ];

  Future<void> open(WidgetTester tester, {bool dark = false, required FakeMessengerApi api}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final d = fakeDeps(messenger: api);
    await tester.pumpWidget(themedHost(themePacks.first, dark, MessengerPanel(dependencies: d, embedded: true)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('bridged chats are rows of the Chats list, among Decillion\'s own, with the network on the avatar', (tester) async {
    await open(tester, api: withChats());
    expect(find.text('Dana Whitfield'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Pixel Guild'), findsOneWidget, reason: 'a Discord server is grouped as a space');
    expect(find.byType(NetworkMark), findsWidgets);
    expect(find.textContaining('Messengers', findRichText: true), findsWidgets, reason: 'the filter appears once a messenger is connected');
    // Decillion's own chats are still there.
    expect(find.text('Decillion assistant'), findsNothing); // the saved chat is not in the list
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the Messengers filter shows only messenger chats, and search finds across both', (tester) async {
    await open(tester, api: withChats());
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('chat-filters')), matching: find.textContaining('Messengers', findRichText: true)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Dana Whitfield'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'fam');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Dana Whitfield'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('opening a messenger chat opens its page, not a Decillion chat', (tester) async {
    final api = withChats()..messages['dana'] = [msg(r'$1', 'lunch at 1?', chat: 'dana', name: 'Dana')];
    await open(tester, api: api);
    await tester.tap(find.text('Dana Whitfield'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(BridgedChatPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('without any messenger the list is exactly as before: no Messengers filter', (tester) async {
    await open(tester, api: FakeMessengerApi()..streaming = false);
    expect(find.textContaining('Messengers', findRichText: true), findsNothing);
    expect(find.byType(NetworkMark), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('messenger chats are mixed with Decillion\'s by the time of their last message, not put after them', (tester) async {
    final api = FakeMessengerApi()
      ..streaming = false
      ..platformList = const [MessengerPlatform(id: 'telegram', name: 'Telegram', state: 'up', support: 'supported', logins: [MessengerLogin(id: 'l', name: 'me', state: 'CONNECTED')])]
      ..chatList = [
        BridgedChat(id: 'a', platform: 'telegram', title: 'Newest messenger chat', kind: 'dm', activityAt: DateTime(2026, 3, 5).millisecondsSinceEpoch),
        BridgedChat(id: 'b', platform: 'whatsapp', title: 'Between the two', kind: 'dm', activityAt: DateTime(2026, 3, 4, 9, 30).millisecondsSinceEpoch),
        BridgedChat(id: 'c', platform: 'signal', title: 'Oldest messenger chat', kind: 'dm', activityAt: DateTime(2026, 3, 1).millisecondsSinceEpoch),
      ];
    await open(tester, api: api);
    // The agents strip above the list also shows AlphaBot: the row is the last match.
    double top(String t) => tester.getTopLeft(find.text(t).last).dy;
    // Decillion's own chats of the fixture: Maya Chen (4 Mar 09:40) is newer than AlphaBot (09:20).
    final order = ['Newest messenger chat', 'Maya Chen', 'Between the two', 'AlphaBot', 'Oldest messenger chat'];
    final ys = [for (final t in order) top(t)];
    expect(ys, orderedEquals([...ys]..sort()), reason: 'one list, newest first: $order at $ys');
    await tester.pumpWidget(const SizedBox());
  });
}
