import 'dart:typed_data';

import 'package:aseman/src/agui/agui.dart';
import 'package:aseman/src/data/repositories/agent_overlay_repository.dart';
import 'package:aseman/src/features/bridges/agent_reply.dart';
import 'package:aseman/src/features/bridges/agent_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fake_aseman_service.dart';
import 'fakes.dart';
import 'themed.dart';

const _noContext = <String, dynamic>{'messages': <Object>[]};
const _card = '```agui\n{"version":"decillion.surface/v1","root":{"c":"Card","p":{"title":"Invoice 7","content":"Due Friday"}}}\n```';

void main() {
  group('what a run said, when it finishes', () {
    late FakeAgentApi agents;
    late AgentChatController ctl;
    final at = DateTime(2026, 1, 1);

    setUp(() {
      agents = FakeAgentApi();
      ctl = AgentChatController(agents, platform: 'telegram', chatId: 'chat1', pollEvery: const Duration(milliseconds: 10));
    });
    tearDown(() => ctl.dispose());

    Future<void> finish() => Future<void>.delayed(const Duration(milliseconds: 150));

    test('is every agent line since the instruction, not only the last: a card and then a line keep the card', () async {
      await ctl.load();
      agents.runScript.add({'status': 'done', 'reply': 'It is above.'});
      agents.history = [
        (role: 'person', text: 'Summarise', at: at),
        (role: 'agent', text: _card, at: at),
        (role: 'agent', text: 'It is above.', at: at),
      ];
      await ctl.ask('Summarise', _noContext);
      await finish();
      expect(ctl.exchanges.single.reply, '$_card\n\nIt is above.');
    });

    test('lines of earlier runs are not mixed in', () async {
      await ctl.load();
      agents.runScript.add({'status': 'done', 'reply': 'Second answer.'});
      agents.history = [
        (role: 'person', text: 'First', at: at),
        (role: 'agent', text: 'First answer.', at: at),
        (role: 'person', text: 'Second', at: at),
        (role: 'agent', text: 'Second answer.', at: at),
      ];
      await ctl.ask('Second', _noContext);
      await finish();
      expect(ctl.exchanges.single.reply, 'Second answer.');
    });

    test('when the thread does not end with this run\'s instruction, the run\'s own reply stays', () async {
      await ctl.load();
      agents.runScript.add({'status': 'done', 'reply': 'Mine.'});
      agents.history = [
        (role: 'person', text: 'Another run began after', at: at),
        (role: 'agent', text: 'Not mine.', at: at),
      ];
      await ctl.ask('Summarise', _noContext);
      await finish();
      expect(ctl.exchanges.single.reply, 'Mine.');
    });

    test('an unreadable thread leaves the reply the run gave', () async {
      await ctl.load();
      agents.runScript.add({'status': 'done', 'reply': 'Mine.'});
      final failing = _ThreadFails(agents);
      final c = AgentChatController(failing, platform: 'telegram', chatId: 'x', pollEvery: const Duration(milliseconds: 10));
      addTearDown(c.dispose);
      await c.ask('Summarise', _noContext);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(c.exchanges.single.reply, 'Mine.');
    });

    test('the files the agent made are kept with the run', () async {
      await ctl.load();
      agents.runScript.add({'status': 'done', 'reply': 'Done.', 'files': ['f' * 32, 'e' * 32]});
      await ctl.ask('Make a report', _noContext);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(ctl.exchanges.single.files, ['f' * 32, 'e' * 32]);
    });
  });

  group('where an agent thread lives', () {
    test('is read when the chat opens and again when a run finishes, since the first run makes the thread', () async {
      final agents = FakeAgentApi();
      final ctl = AgentChatController(agents, platform: 'telegram', chatId: 'c', pollEvery: const Duration(milliseconds: 10));
      addTearDown(ctl.dispose);
      await ctl.load();
      expect(ctl.hasDesk, isFalse, reason: 'no thread yet');
      agents.threadSpace = 's' * 32;
      agents.threadRoom = 'r' * 32;
      agents.history = [(role: 'person', text: 'Hi', at: DateTime(2026)), (role: 'agent', text: 'Hello', at: DateTime(2026))];
      agents.runScript.add({'status': 'done', 'reply': 'Hello'});
      await ctl.ask('Hi', _noContext);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(ctl.spaceId, 's' * 32);
      expect(ctl.roomId, 'r' * 32);
      expect(ctl.hasDesk, isTrue);
    });

    test('a node that does not say leaves it unknown, and nothing is offered', () async {
      final agents = FakeAgentApi()..history = [(role: 'person', text: 'Hi', at: DateTime(2026))];
      final ctl = AgentChatController(agents, platform: 'telegram', chatId: 'c');
      addTearDown(ctl.dispose);
      await ctl.load();
      expect(ctl.hasDesk, isFalse);
    });

    testWidgets('an approval card or Elpian program in a reply acts on that thread', (tester) async {
      final service = FakeAsemanService();
      final e = AgentExchange(runId: 'r', instruction: 'x', startedAt: DateTime.now(), status: 'done', reply: 'Hello');
      await tester.pumpWidget(themedHost(
        themePacks.first,
        false,
        Scaffold(body: AgentExchangeCard(exchange: e, platformName: 'WhatsApp', host: AgentRichHost(service: service).inThread('s' * 32, 'r' * 32), onCancel: () {}, onAnswer: (_) {}, onUseAsDraft: (_) {}, onSendAsMe: (_) async {})),
      ));
      await tester.pump();
      final actions = tester.widget<AgUiActions>(find.byType(AgUiActions));
      expect(actions.spaceId, 's' * 32);
      expect(actions.roomId, 'r' * 32);
    });
  });

  group('files an agent made', () {
    testWidgets('are chips with the file\'s name, and nothing without a node', (tester) async {
      tester.view.physicalSize = const Size(420, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = FakeAsemanService();
      final file = await service.uploadFile(FakeAsemanService.homeId, name: 'report.pdf', mime: 'application/pdf', bytes: Uint8List.fromList([1, 2, 3]));
      final e = AgentExchange(runId: 'r', instruction: 'x', startedAt: DateTime.now(), status: 'done', reply: 'Here', files: [file.id]);
      Widget card(AgentRichHost host) => themedHost(
            themePacks.first,
            false,
            Scaffold(body: SingleChildScrollView(child: AgentExchangeCard(exchange: e, platformName: 'WhatsApp', host: host, onCancel: () {}, onAnswer: (_) {}, onUseAsDraft: (_) {}, onSendAsMe: (_) async {}))),
          );
      await tester.pumpWidget(card(AgentRichHost(service: service)));
      await tester.pump();
      await tester.pump();
      expect(find.text('report.pdf'), findsOneWidget);
      await tester.pumpWidget(card(const AgentRichHost()));
      await tester.pump();
      expect(find.text('report.pdf'), findsNothing);
      expect(find.byType(ActionChip), findsNothing);
    });
  });
}

/// A thread that cannot be read.
class _ThreadFails extends FakeAgentApi {
  _ThreadFails(FakeAgentApi from) {
    runScript.addAll(from.runScript);
  }
  @override
  Future<List<({String role, String text, DateTime at})>> thread(String key) async => throw Exception('offline');
}
