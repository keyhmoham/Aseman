import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:aseman/src/features/bridges/bridged_chat_page.dart';
import 'package:aseman/src/shared/widgets/floating_chat_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// A messenger chat wears the same chrome as a Decillion chat: a floating, rounded app bar
/// that collapses as the person comes back down to the latest messages, and a floating,
/// rounded composer that does not touch the edges of the screen.
void main() {
  late FakeMessengerApi api;
  late MessengerRepository repo;

  Future<void> open(WidgetTester tester, {int messages = 1, Size size = const Size(900, 1600)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = FakeMessengerApi()
      ..chatList = [chatOf()]
      ..messages['chat1'] = [for (var i = 1; i <= messages; i++) msg('\$$i', 'message number $i', ts: i, me: i.isEven)];
    repo = MessengerRepository(api);
    await repo.init();
    await tester.pumpWidget(MaterialApp(home: BridgedChatPage(repo: repo, api: api, chatId: 'chat1', platformName: 'Telegram')));
    await tester.pump();
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    repo.dispose();
  }

  double barHeight(WidgetTester tester) => tester.getSize(find.byType(FloatingChatPill)).height;

  testWidgets('the app bar is a floating, rounded glass pill, inset from the screen edges', (tester) async {
    await open(tester);
    expect(find.byType(FloatingChatHeader), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    final pill = tester.getRect(find.byType(FloatingChatPill));
    expect(pill.left, 0, reason: 'the pill frame spans the width and insets its glass itself');
    final glass = tester.getRect(find.descendant(of: find.byType(FloatingChatPill), matching: find.byType(ClipPath)).first);
    expect(glass.left, greaterThanOrEqualTo(8), reason: 'the glass floats off the edge');
    expect(glass.right, lessThanOrEqualTo(900 - 8));
    expect(find.text('Dana'), findsWidgets);
    expect(find.byKey(const ValueKey('chat-subtitle')), findsOneWidget);
    await close(tester);
  });

  testWidgets('the bar is big at the start of the conversation and collapses at the latest messages', (tester) async {
    await open(tester, messages: 60);
    // A long chat opens at its latest messages: the bar is the slim one.
    final slim = barHeight(tester);
    expect(slim, closeTo(56, 1));
    // Going back to the oldest messages expands it.
    await tester.drag(find.byKey(const ValueKey('timeline')), const Offset(0, 6000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byKey(const ValueKey('timeline')), const Offset(0, 6000));
    await tester.pump();
    expect(barHeight(tester), greaterThan(slim + 40), reason: 'expanded at the start of the conversation');
    await close(tester);
  });

  testWidgets('the composer is an inset, rounded, elevated bar, not a strip across the screen', (tester) async {
    await open(tester);
    final field = tester.getRect(find.byKey(const ValueKey('composer')));
    final shell = find.ancestor(
      of: find.byKey(const ValueKey('composer')),
      matching: find.byWidgetPredicate((w) => w is Material && w.elevation > 0 && w.borderRadius != null),
    );
    expect(shell, findsOneWidget, reason: 'one rounded, lifted shell holds the whole bar');
    final box = tester.getRect(shell);
    expect(box.left, greaterThanOrEqualTo(10), reason: 'floats off the left edge');
    expect(box.right, lessThanOrEqualTo(900 - 10), reason: 'floats off the right edge');
    expect(box.height, greaterThanOrEqualTo(56));
    expect(field.left, greaterThan(box.left));
    final material = tester.widget<Material>(shell);
    expect(material.borderRadius, isNotNull);
    expect(material.elevation, greaterThan(0));
    // The text field and Send share the one bar (Attach too, where the chat allows files).
    expect(find.descendant(of: shell, matching: find.byKey(const ValueKey('send'))), findsOneWidget);
    await close(tester);
  });

  testWidgets('on a phone the bar keeps the subtitle and the composer still fits', (tester) async {
    await open(tester, size: const Size(390, 800));
    expect(find.byKey(const ValueKey('chat-subtitle')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byKey(const ValueKey('composer')), 'a line\nand another\nand a third');
    await tester.pump();
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
