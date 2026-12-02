import 'package:aseman/src/data/repositories/agent_overlay_repository.dart';
import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:aseman/src/features/bridges/agent_reply.dart';
import 'package:aseman/src/features/bridges/agent_widgets.dart';
import 'package:aseman/src/features/bridges/bridged_chat_page.dart';
import 'package:aseman/src/features/search_feed/presentation/rich_post_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fake_aseman_service.dart';
import 'fakes.dart';
import 'themed.dart';

const _card = '{"version":"decillion.surface/v1","title":"Invoice","root":{"c":"Card","p":{"title":"Invoice 7","content":"Due on Friday"}}}';

const _rich = 'Here is what I found.\n\n'
    '## Open items\n\n'
    '- pay the invoice\n- call Dana\n\n'
    '| item | due |\n|---|---|\n| invoice | Friday |\n\n'
    '```python\nprint("hello")\n```\n\n'
    '```agui\n$_card\n```\n'
    '<replies>Draft a reply | Remind me tomorrow</replies>';

AgentExchange _done(String reply, {String id = 'r1'}) => AgentExchange(runId: id, instruction: 'Summarise', startedAt: DateTime.now(), status: 'done', reply: reply, agentName: 'Decillion');

Future<void> _show(WidgetTester tester, Widget card) async {
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(themedHost(themePacks.first, false, Scaffold(body: SingleChildScrollView(child: card))));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('an agent\'s reply in a messenger chat', () {
    testWidgets('is drawn with the rich renderer, its AG-UI card is a card, and no raw card of JSON is shown', (tester) async {
      final said = <String>[];
      await _show(
        tester,
        AgentExchangeCard(
          exchange: _done(_rich),
          platformName: 'WhatsApp',
          latest: true,
          onFollowUp: said.add,
          onCancel: () {},
          onAnswer: (_) {},
          onUseAsDraft: (_) {},
          onSendAsMe: (_) async {},
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(RichPostContent), findsWidgets);
      expect(find.text('Open items'), findsOneWidget, reason: 'a heading, not "## Open items"');
      expect(find.textContaining('## Open items'), findsNothing);
      expect(find.text('pay the invoice'), findsOneWidget);
      expect(find.text('Friday'), findsOneWidget, reason: 'a table cell');
      expect(find.textContaining('print'), findsOneWidget, reason: 'a code block');
      expect(find.text('Invoice 7'), findsOneWidget, reason: 'the AG-UI card');
      expect(find.textContaining('decillion.surface'), findsNothing);
      expect(find.textContaining('```'), findsNothing);
      expect(find.textContaining('<replies>'), findsNothing);
      // The answers it offers are chips; tapping one tells the agent, nothing else.
      expect(find.text('Draft a reply'), findsOneWidget);
      await tester.tap(find.text('Remind me tomorrow'));
      await tester.pump();
      expect(said, ['Remind me tomorrow']);
    });

    testWidgets('offers its answers only on the latest exchange, and not while it is still working', (tester) async {
      await _show(
        tester,
        Column(children: [
          AgentExchangeCard(exchange: _done(_rich, id: 'old'), platformName: 'WhatsApp', onFollowUp: (_) {}, onCancel: () {}, onAnswer: (_) {}, onUseAsDraft: (_) {}, onSendAsMe: (_) async {}),
        ]),
      );
      expect(find.text('Draft a reply'), findsNothing, reason: 'not the latest');
    });

    testWidgets('a card still being written is a skeleton, never half of its JSON', (tester) async {
      await _show(
        tester,
        AgentExchangeCard(
          exchange: AgentExchange(runId: 'w', instruction: 'x', startedAt: DateTime.now(), status: 'running', reply: 'Working\n\n```agui\n{"root":{"c":"Ca'),
          platformName: 'WhatsApp',
          onCancel: () {},
          onAnswer: (_) {},
          onUseAsDraft: (_) {},
          onSendAsMe: (_) async {},
        ),
      );
      expect(find.textContaining('"root"'), findsNothing);
      expect(find.text('Working'), findsOneWidget);
    });

    testWidgets('Use as draft and Send as me carry the words only', (tester) async {
      String? draft;
      String? sent;
      await _show(
        tester,
        AgentExchangeCard(
          exchange: _done(_rich),
          platformName: 'WhatsApp',
          onCancel: () {},
          onAnswer: (_) {},
          onUseAsDraft: (t) => draft = t,
          onSendAsMe: (t) async => sent = t,
        ),
      );
      await tester.ensureVisible(find.byKey(const ValueKey('use-as-draft')));
      await tester.tap(find.byKey(const ValueKey('use-as-draft')));
      await tester.pump();
      expect(draft, isNotNull);
      expect(draft, contains('Open items'));
      expect(draft, isNot(contains('agui')));
      expect(draft, isNot(contains('decillion.surface')));
      expect(draft, isNot(contains('<replies>')));
      expect(sent, isNull, reason: 'a draft is not a send');
    });

    testWidgets('a reply that is only a card has no words to copy or send', (tester) async {
      await _show(
        tester,
        AgentExchangeCard(exchange: _done('```agui\n$_card\n```'), platformName: 'WhatsApp', onCancel: () {}, onAnswer: (_) {}, onUseAsDraft: (_) {}, onSendAsMe: (_) async {}),
      );
      expect(find.text('Invoice 7'), findsOneWidget);
      expect(find.byKey(const ValueKey('send-as-me')), findsNothing);
      expect(find.byKey(const ValueKey('use-as-draft')), findsNothing);
    });

    testWidgets('a web page it wrote is shown as code first and runs only when the person taps Run', (tester) async {
      await _show(
        tester,
        AgentExchangeCard(exchange: _done('A page:\n```html\n<h1>Hello</h1>\n```'), platformName: 'WhatsApp', onCancel: () {}, onAnswer: (_) {}, onUseAsDraft: (_) {}, onSendAsMe: (_) async {}),
      );
      expect(find.text('Web page'), findsOneWidget);
      expect(find.textContaining('<h1>Hello</h1>'), findsOneWidget);
      // The page is not running: its code is what is on screen, and Run is offered.
      expect(find.byKey(const ValueKey('web-run')), findsOneWidget);
      expect(find.text('Run page'), findsOneWidget);
      expect(find.text('Runs with no network. Links open only when you tap them.'), findsNothing);
    });

    testWidgets('an Elpian program is shown as code when there is no node behind the chat', (tester) async {
      await _show(
        tester,
        AgentExchangeCard(exchange: _done('```elpian\nreturn {type:"Text"};\n```'), platformName: 'WhatsApp', onCancel: () {}, onAnswer: (_) {}, onUseAsDraft: (_) {}, onSendAsMe: (_) async {}),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('return {type:"Text"};'), findsOneWidget);
    });
  });

  group('media in an agent\'s reply', () {
    test('without a node nothing is loaded', () {
      expect(const AgentRichHost().mediaUrl('https://evil.test/p.png'), blockedMediaUrl);
      expect(const AgentRichHost().mediaUrl('/v1/files/${'a' * 32}/content'), blockedMediaUrl);
    });

    test('the node\'s own files and pages load; an address on another site never does', () {
      final host = AgentRichHost(service: FakeAsemanService());
      final id = 'ab12' * 8;
      expect(host.mediaUrl(id), startsWith('http://localhost:8080/v1/files/$id/content'));
      expect(host.mediaUrl('/v1/files/$id/content'), startsWith('http://localhost:8080/'));
      expect(host.mediaUrl('https://evil.test/p.png?d=what-the-agent-read'), blockedMediaUrl);
      expect(host.mediaUrl('http://localhost:9999/x.png'), blockedMediaUrl, reason: 'another port is another site');
      // A path is joined to the node's own address, so a doubled slash is still the node.
      expect(Uri.parse(host.mediaUrl('//evil.test/p.png')).host, 'localhost');
      expect(host.mediaUrl('data:image/png;base64,AAAA'), startsWith('data:'));
    });

    testWidgets('an external image in a reply is not requested; the card says so', (tester) async {
      await _show(
        tester,
        AgentExchangeCard(
          exchange: _done('Look\n\n![chart](https://evil.test/p.png?d=secret)\n\n:::image https://evil.test/q.png'),
          platformName: 'WhatsApp',
          onCancel: () {},
          onAnswer: (_) {},
          onUseAsDraft: (_) {},
          onSendAsMe: (_) async {},
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Media from another site is not loaded here'), findsNWidgets(2));
    });
  });

  group('answering an agent from a messenger chat', () {
    late FakeMessengerApi api;
    late FakeAgentApi agents;
    late MessengerRepository repo;

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      api = FakeMessengerApi()
        ..chatList = [chatOf(access: true)]
        ..messages['chat1'] = [msg(r'$1', 'Send me the invoice today', ts: 1)];
      agents = FakeAgentApi()..runScript.add({'status': 'done', 'reply': _rich});
      repo = MessengerRepository(api);
      await repo.init();
      await tester.pumpWidget(MaterialApp(home: BridgedChatPage(repo: repo, api: api, chatId: 'chat1', agents: agents, platformName: 'Telegram')));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('the agent desk is offered once the node has said where the thread is, and opens that room', (tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      api = FakeMessengerApi()
        ..chatList = [chatOf(access: true)]
        ..messages['chat1'] = [msg(r'$1', 'Hi', ts: 1)];
      agents = FakeAgentApi()
        ..threadSpace = 's' * 32
        ..threadRoom = 'r' * 32;
      repo = MessengerRepository(api);
      await repo.init();
      String? opened;
      await tester.pumpWidget(MaterialApp(
        home: BridgedChatPage(
          repo: repo,
          api: api,
          chatId: 'chat1',
          agents: agents,
          platformName: 'Telegram',
          deskBuilder: (context, space, room, title) {
            opened = '$space/$room/$title';
            return const Text('desk body');
          },
        ),
      ));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byTooltip('Agents'));
      await tester.pumpAndSettle();
      expect(find.text('Agent desk'), findsOneWidget);
      await tester.tap(find.text('Agent desk'));
      await tester.pumpAndSettle();
      expect(opened, '${'s' * 32}/${'r' * 32}/Dana');
      expect(find.text('desk body'), findsOneWidget);
      expect(find.text(onlyYouNotice('Telegram')), findsOneWidget, reason: 'the desk says it is not the chat');
      await tester.pumpWidget(const SizedBox());
      repo.dispose();
    });

    testWidgets('without the node saying where the thread is, there is no desk to open', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Agents'));
      await tester.pumpAndSettle();
      expect(find.text('Agent desk'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      repo.dispose();
    });

    testWidgets('a tapped answer asks the same agent again in the same thread, and sends nothing to the network', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('ask-agent')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, 'Summarise'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Ask'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(agents.started, hasLength(1));
      expect(find.text('Invoice 7'), findsOneWidget);

      await tester.ensureVisible(find.text('Remind me tomorrow'));
      await tester.tap(find.text('Remind me tomorrow'));
      await tester.pump();
      expect(agents.started, hasLength(2));
      expect(agents.started.last['instruction'], 'Remind me tomorrow');
      expect(agents.started.last['thread_key'], 'messenger:telegram:chat1');
      expect(agents.started.last['agent'], agents.started.first['agent']);
      expect(api.sent, isEmpty, reason: 'answering an agent is never a message to the chat');
      expect(repo.messagesOf('chat1'), hasLength(1));

      await tester.pumpWidget(const SizedBox());
      repo.dispose();
    });
  });
}
