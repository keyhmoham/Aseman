
import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/repositories/agent_overlay_repository.dart';
import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('MessengerRepository', () {
    late FakeMessengerApi api;
    late MessengerRepository repo;

    setUp(() {
      api = FakeMessengerApi();
      repo = MessengerRepository(api, pollEvery: const Duration(milliseconds: 30), messagePollEvery: const Duration(milliseconds: 30));
    });
    tearDown(() => repo.dispose());

    test('a server without a gateway shows nothing and is not asked for chats', () async {
      api.isAvailable = false;
      api.chatList = [chatOf()];
      await repo.init();
      expect(repo.available, isFalse);
      expect(repo.chats, isEmpty);
    });

    test('chats come newest first', () async {
      api.chatList = [chatOf(id: 'a', activity: 1), chatOf(id: 'b', activity: 9), chatOf(id: 'c', activity: 5)];
      await repo.init();
      expect(repo.chats.map((c) => c.id), ['b', 'c', 'a']);
    });

    test('opening a chat loads its messages and marks it read', () async {
      api.chatList = [chatOf()];
      api.messages['chat1'] = [msg(r'$1', 'hi', ts: 1), msg(r'$2', 'there', ts: 2)];
      await repo.init();
      await repo.openChat('chat1');
      expect(repo.messagesOf('chat1').map((m) => m.body), ['hi', 'there']);
    });

    test('stream events update chats, messages and typing; a message for an unopened chat is ignored', () async {
      api.chatList = [chatOf(id: 'a', activity: 1)];
      api.messages['a'] = [msg(r'$1', 'hi', chat: 'a')];
      await repo.init();
      await repo.openChat('a');

      repo.applyEvent(GatewayEvent('message', chatId: 'a', message: msg(r'$2', 'new', ts: 5, chat: 'a')));
      expect(repo.messagesOf('a').map((m) => m.body), ['hi', 'new']);

      repo.applyEvent(GatewayEvent('message', chatId: 'zzz', message: msg(r'$9', 'stray', chat: 'zzz')));
      expect(repo.messagesOf('zzz'), isEmpty);

      repo.applyEvent(const GatewayEvent('typing', chatId: 'a', typing: ['Dana']));
      expect(repo.typingIn('a'), ['Dana']);
      repo.applyEvent(const GatewayEvent('typing', chatId: 'a'));
      expect(repo.typingIn('a'), isEmpty);

      repo.applyEvent(GatewayEvent('chat', chat: chatOf(id: 'b', activity: 9)));
      expect(repo.chats.first.id, 'b');
      repo.applyEvent(const GatewayEvent('chat_remove', chatId: 'a'));
      expect(repo.chat('a'), isNull);
      expect(repo.messagesOf('a'), isEmpty);
    });

    test('an edit replaces the message instead of adding a second one', () async {
      api.chatList = [chatOf()];
      api.messages['chat1'] = [msg(r'$1', 'first')];
      await repo.init();
      await repo.openChat('chat1');
      repo.applyEvent(GatewayEvent('message_update', chatId: 'chat1', message: msg(r'$1', 'first (edited)')));
      expect(repo.messagesOf('chat1').map((m) => m.body), ['first (edited)']);
    });

    test('with no event stream (web) it polls chats and the open chat', () async {
      api.streaming = false;
      api.chatList = [chatOf(id: 'a')];
      api.messages['a'] = [msg(r'$1', 'hi', chat: 'a')];
      await repo.init();
      await repo.openChat('a');
      repo.startLive();
      repo.watch('a');

      api.chatList = [chatOf(id: 'a'), chatOf(id: 'b', activity: 9)];
      api.messages['a'] = [msg(r'$1', 'hi', chat: 'a'), msg(r'$2', 'later', ts: 2, chat: 'a')];
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(repo.chats.map((c) => c.id), contains('b'));
      expect(repo.messagesOf('a').map((m) => m.body), ['hi', 'later']);
      repo.stopLive();
    });

    test('sending goes to the gateway once, as typed, and nothing else is sent', () async {
      api.chatList = [chatOf()];
      await repo.init();
      await repo.send('chat1', 'on my way', replyTo: r'$1');
      expect(api.sent, hasLength(1));
      expect(api.sent.single.text, 'on my way');
      expect(api.sent.single.replyTo, r'$1');
    });

    test('a refused send reaches the caller as a message the person can read', () async {
      api.chatList = [chatOf()];
      api.failSend = true;
      await repo.init();
      await expectLater(repo.send('chat1', 'x'), throwsA(isA<GatewayException>().having((e) => e.message, 'message', contains('longer'))));
    });

    test('agent access is stored on the chat, both ways', () async {
      api.chatList = [chatOf()];
      await repo.init();
      await repo.setAgentAccess('chat1', true);
      expect(repo.chat('chat1')!.agentAccess, isTrue);
      await repo.setAgentAccess('chat1', false);
      expect(repo.chat('chat1')!.agentAccess, isFalse);
      expect(api.accessCalls.map((c) => c.allow), [true, false]);
    });

    test('giving agents access never sends a message', () async {
      api.chatList = [chatOf()];
      await repo.init();
      await repo.setAgentAccess('chat1', true);
      expect(api.sent, isEmpty);
    });
  });

  group('agentContextFor', () {
    test('carries the chat and its newest messages, oldest first, and nothing about credentials', () {
      final chat = chatOf(title: 'Dana');
      final ctx = agentContextFor(chat, 'Telegram', [for (var i = 1; i <= 100; i++) msg('\$$i', 'm$i', ts: i)], latest: 5);
      final list = ctx['messages'] as List;
      expect(list, hasLength(5));
      expect((list.first as Map)['text'], 'm96');
      expect((list.last as Map)['text'], 'm100');
      expect(ctx.toString(), isNot(contains('token')));
    });

    test('only the chosen messages when the person picked some', () {
      final chat = chatOf();
      final ctx = agentContextFor(chat, 'Telegram', [msg(r'$1', 'a'), msg(r'$2', 'b', ts: 2), msg(r'$3', 'c', ts: 3)], only: {r'$2'});
      expect([for (final m in ctx['messages'] as List) (m as Map)['text']], ['b']);
    });

    test('redacted messages are not shown to an agent', () {
      final ctx = agentContextFor(chatOf(), 'Telegram', [msg(r'$1', 'secret', redacted: true), msg(r'$2', 'ok', ts: 2)]);
      expect(ctx.toString(), isNot(contains('secret')));
    });
  });

  group('AgentChatController', () {
    late FakeAgentApi agents;
    late AgentChatController ctl;

    setUp(() {
      agents = FakeAgentApi();
      ctl = AgentChatController(agents, platform: 'telegram', chatId: 'chat1', pollEvery: const Duration(milliseconds: 20));
    });
    tearDown(() => ctl.dispose());

    test('one thread per chat', () => expect(ctl.threadKey, 'messenger:telegram:chat1'));

    test('earlier questions come back as exchanges with their answers', () async {
      agents.history = [
        (role: 'person', text: 'Summarise', at: DateTime(2026, 1, 1)),
        (role: 'agent', text: 'Dana wants the invoice.', at: DateTime(2026, 1, 1)),
      ];
      await ctl.load();
      expect(ctl.exchanges, hasLength(1));
      expect(ctl.exchanges.single.instruction, 'Summarise');
      expect(ctl.exchanges.single.reply, 'Dana wants the invoice.');
      expect(ctl.choices.map((c) => c.id), ['brain', 'a1']);
    });

    test('asking starts a run with the context and follows it until there is an answer', () async {
      await ctl.load();
      final e = await ctl.ask('Summarise', {'messages': <Object>[]}, about: 'the latest 3 messages');
      expect(e, isNotNull);
      expect(agents.started.single['thread_key'], 'messenger:telegram:chat1');
      expect(agents.started.single['instruction'], 'Summarise');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(e!.finished, isTrue);
      expect(e.reply, contains('invoice'));
    });

    test('a question from the agent is shown and the answer is passed back', () async {
      // A run that is waiting keeps returning its question until it is answered.
      for (var i = 0; i < 50; i++) {
        agents.runScript.add({
          'status': 'waiting',
          'question': {'id': 'q1', 'question': 'Which invoice?', 'options': ['March', 'April']},
        });
      }
      await ctl.load();
      final e = (await ctl.ask('Send it', {'messages': <Object>[]}))!;
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(e.question, 'Which invoice?');
      expect(e.options, ['March', 'April']);
      await ctl.answer(e, 'March');
      expect(agents.answers, ['run-1/q1/March']);
    });

    test('a failed start is reported and leaves no half-made exchange', () async {
      final failing = _FailingAgents();
      final c = AgentChatController(failing, platform: 'telegram', chatId: 'x');
      await c.ask('hi', {});
      expect(c.error, isNotNull);
      expect(c.exchanges, isEmpty);
      c.dispose();
    });

    test('clearing forgets the thread on the Decillion side too', () async {
      await ctl.load();
      await ctl.ask('Summarise', {'messages': <Object>[]});
      await ctl.clear();
      expect(agents.cleared, ['messenger:telegram:chat1']);
      expect(ctl.exchanges, isEmpty);
    });
  });
}

class _FailingAgents extends FakeAgentApi {
  @override
  Future<({String runId, String status, String agentName})> start({
    required String agent,
    required String instruction,
    required String threadKey,
    required Map<String, dynamic> context,
    bool computer = true,
    bool memory = true,
    String submission = '',
  }) async =>
      throw Exception('Not enough credits');
}
