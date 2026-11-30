import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:aseman/src/features/bridges/agent_widgets.dart';
import 'package:aseman/src/features/bridges/bridged_chat_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// The rules the person was promised, tested through the screen they touch:
/// an agent never sends anything to the network; a chat is only read by agents
/// after the person agrees; sending an agent's text is a separate, confirmed act.
void main() {
  late FakeMessengerApi api;
  late FakeAgentApi agents;
  late MessengerRepository repo;

  Future<void> open(WidgetTester tester, {bool access = false}) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = FakeMessengerApi()
      ..chatList = [chatOf(access: access)]
      ..messages['chat1'] = [msg(r'$1', 'Send me the invoice today', ts: 1)];
    agents = FakeAgentApi();
    repo = MessengerRepository(api);
    await repo.init();
    await tester.pumpWidget(MaterialApp(
      home: BridgedChatPage(repo: repo, api: api, chatId: 'chat1', agents: agents, platformName: 'Telegram'),
    ));
    await tester.pump();
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    repo.dispose();
  }

  Future<void> askSummary(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('ask-agent')));
    await tester.pumpAndSettle();
  }

  Future<void> pickSummariseAndAsk(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(ActionChip, 'Summarise'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Ask'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the chat and a Send action that sends exactly what was typed', (tester) async {
    await open(tester);
    expect(find.text('Send me the invoice today'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('composer')), 'On it');
    await tester.pump(); // Send turns on once there is something to send
    await tester.tap(find.byKey(const ValueKey('send')));
    await tester.pump();
    expect(api.sent.map((s) => s.text), ['On it']);
    await close(tester);
  });

  testWidgets('asking an agent first asks permission, and "Cancel" reads and sends nothing', (tester) async {
    await open(tester);
    await askSummary(tester);
    expect(find.text('Let your agents read this chat?'), findsOneWidget);
    expect(find.textContaining('never sent to Telegram'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.accessCalls, isEmpty);
    expect(agents.started, isEmpty);
    expect(api.sent, isEmpty);
    expect(find.text('Ask an agent'), findsNothing);
    await close(tester);
  });

  testWidgets('after consent the agent is asked, the answer is shown apart from the chat, and nothing is sent to the network', (tester) async {
    await open(tester);
    await askSummary(tester);
    await tester.tap(find.text('Allow for this chat'));
    await tester.pumpAndSettle();
    expect(api.accessCalls.map((c) => c.allow), [true]);

    await pickSummariseAndAsk(tester);
    expect(agents.started, hasLength(1));
    expect(agents.started.single['thread_key'], 'messenger:telegram:chat1');
    expect((agents.started.single['context'] as Map)['messages'], isNotEmpty);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Dana wants the invoice today.'), findsOneWidget);
    expect(find.text(onlyYouNotice('Telegram')), findsOneWidget);
    expect(api.sent, isEmpty, reason: 'an agent exchange must never reach the network');
    expect(repo.messagesOf('chat1'), hasLength(1), reason: 'and never becomes a chat message');
    await close(tester);
  });

  testWidgets('when access was already given there is no second question', (tester) async {
    await open(tester, access: true);
    await askSummary(tester);
    expect(find.text('Let your agents read this chat?'), findsNothing);
    expect(find.text('Ask an agent'), findsWidgets, reason: 'the ask sheet opened directly');
    expect(api.accessCalls, isEmpty, reason: 'access was already given, so it is not asked for or changed again');
    await close(tester);
  });

  testWidgets('"Use as draft" fills the composer and sends nothing', (tester) async {
    await open(tester, access: true);
    await askSummary(tester);
    await pickSummariseAndAsk(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('use-as-draft')));
    await tester.pump();
    final field = tester.widget<TextField>(find.byKey(const ValueKey('composer')));
    expect(field.controller!.text, 'Dana wants the invoice today.');
    expect(api.sent, isEmpty);
    await close(tester);
  });

  testWidgets('"Send as me…" needs a confirmation: cancelling sends nothing, confirming sends once', (tester) async {
    await open(tester, access: true);
    await askSummary(tester);
    await pickSummariseAndAsk(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('send-as-me')));
    await tester.pumpAndSettle();
    expect(find.text('Send to Telegram as you?'), findsOneWidget);
    expect(api.sent, isEmpty, reason: 'nothing is sent while the question is open');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.sent, isEmpty);

    await tester.tap(find.byKey(const ValueKey('send-as-me')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();
    expect(api.sent.map((s) => s.text), ['Dana wants the invoice today.']);
    await close(tester);
  });

  testWidgets('stopping agent access is one tap away and is stored on the chat', (tester) async {
    await open(tester, access: true);
    await tester.tap(find.byTooltip('Agents'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop agents reading this chat'));
    await tester.pumpAndSettle();
    expect(api.accessCalls.map((c) => c.allow), [false]);
    expect(repo.chat('chat1')!.agentAccess, isFalse);
    await close(tester);
  });

  testWidgets('without Decillion agents the chat is a plain chat: no agent controls', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = FakeMessengerApi()..chatList = [chatOf()];
    repo = MessengerRepository(api);
    await repo.init();
    await tester.pumpWidget(MaterialApp(home: BridgedChatPage(repo: repo, api: api, chatId: 'chat1', platformName: 'Telegram')));
    await tester.pump();
    expect(find.byKey(const ValueKey('ask-agent')), findsNothing);
    expect(find.byTooltip('Agents'), findsNothing);
    await close(tester);
  });
}
