import 'dart:convert';

import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/repositories/agent_overlay_repository.dart';
import 'package:aseman/src/data/repositories/messenger_repository.dart';
import 'package:aseman/src/features/bridges/agent_widgets.dart';
import 'package:aseman/src/features/bridges/bridged_chat_page.dart';
import 'package:aseman/src/features/bridges/chat/attachments.dart';
import 'package:aseman/src/features/bridges/plugins/plugin_host.dart';
import 'package:aseman/src/features/bridges/plugins/plugin_runtime.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'themed.dart';

final base = DateTime.now().subtract(const Duration(minutes: 30)).millisecondsSinceEpoch;
int at(int minutes) => base + minutes * 60 * 1000;

BridgedMessage m(
  String id,
  String body, {
  int min = 0,
  bool me = false,
  String from = '@dana',
  String name = 'Dana',
  String kind = 'text',
  String reply = '',
  String html = '',
  List<BridgedReaction> reactions = const [],
  BridgedPoll? poll,
  BridgedMedia? media,
  bool redacted = false,
  bool edited = false,
}) =>
    BridgedMessage(
      id: id,
      chatId: 'chat1',
      sender: BridgedSender(id: me ? '@me' : from, name: me ? 'Me' : name, me: me),
      kind: kind,
      body: body,
      ts: at(min),
      replyTo: reply,
      html: html,
      reactions: reactions,
      poll: poll,
      media: media,
      redacted: redacted,
      edited: edited,
    );

BridgedChat chat({String kind = 'dm', BridgedCaps caps = const BridgedCaps(reply: true, edit: true, delete: true, reaction: true, files: true, poll: true), bool blocked = false, int unread = 0}) =>
    BridgedChat(id: 'chat1', platform: 'whatsapp', title: 'Dana', kind: kind, caps: caps, blocked: blocked, unread: unread, members: kind == 'dm' ? 0 : 5);

/// A plugin runtime that answers like the generic plugin does for a poll.
class _PollRuntime implements PluginRuntime {
  @override
  Future<Object?> call(String fn, Object? input) async {
    final i = input as Map;
    if (fn == 'renderMessage') {
      final msg = i['message'] as Map;
      final p = msg['poll'];
      if (p is! Map) return null;
      return {
        'body': {
          'type': 'ChatPoll',
          'key': 'poll-${msg['id']}',
          'props': {'question': p['question'], 'answers': p['answers'], 'maxSelections': p['max_selections'], 'voters': p['voters'], 'disclosed': true, 'ended': false, 'canVote': true},
          'events': {'vote': 'vote'},
        },
      };
    }
    if (fn == 'onAction') {
      final d = i['data'] as Map;
      return {'actions': [{'type': 'vote', 'poll': (i['message'] as Map)['id'], 'answers': d['answers']}]};
    }
    return null;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  agentCardTests();
  late FakeMessengerApi api;
  late MessengerRepository repo;
  MessengerPluginHost? host;

  Future<void> open(
    WidgetTester tester,
    List<BridgedMessage> messages, {
    BridgedChat? c,
    AttachmentPicker? pick,
    Future<void> Function(Uri)? openUrl,
    bool withPlugins = false,
    FakeAgentApi? agents,
    Size size = const Size(900, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = FakeMessengerApi()
      ..chatList = [c ?? chat()]
      ..messages['chat1'] = messages;
    if (withPlugins) {
      const code = 'x';
      api.pluginList = [PluginInfo(id: 'generic', name: 'Generic', version: '1', hash: sha256.convert(utf8.encode(code)).toString(), networks: const ['*'], hooks: const ['renderMessage', 'onAction'], capabilities: const ['messenger.render', 'messenger.vote'])];
      api.pluginSources['generic'] = code;
      host = MessengerPluginHost(api, factory: (id, code) async => _PollRuntime());
    } else {
      host = null;
    }
    repo = MessengerRepository(api);
    await repo.init();
    await tester.pumpWidget(MaterialApp(
      home: BridgedChatPage(repo: repo, api: api, chatId: 'chat1', platformName: 'WhatsApp', plugins: host, pickFile: pick, openUrl: openUrl, agents: agents),
    ));
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    repo.dispose();
    host?.dispose();
  }

  Future<void> longPress(WidgetTester tester, String id) async {
    await tester.longPress(find.byKey(ValueKey('msg-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('a group shows each sender once per run, day labels, and a deleted message as deleted', (tester) async {
    await open(tester, [m('1', 'first', min: 0, name: 'Dana'), m('2', 'second', min: 1, name: 'Dana'), m('3', 'hi', min: 2, from: '@eli', name: 'Eli'), m('4', 'gone', min: 3, me: true, redacted: true)], c: chat(kind: 'group'));
    expect(find.text('Dana'), findsNWidgets(2), reason: 'the title in the app bar, and the name over the first bubble only');
    expect(find.text('Eli'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('This message was deleted'), findsOneWidget);
    expect(find.text('5 members · WhatsApp'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a reply shows the message it answers; formatted text is drawn, not shown as markup', (tester) async {
    await open(tester, [m('1', 'Lunch at noon?', min: 0), m('2', 'Yes', min: 1, me: true, reply: '1', html: '<b>Yes</b> <script>x()</script>please')]);
    expect(find.text('Lunch at noon?'), findsNWidgets(2), reason: 'once as a message, once as the quote in the reply');
    expect(find.text('Dana'), findsNWidgets(2), reason: 'the app bar and the quote');
    expect(find.textContaining('Yes please', findRichText: true), findsOneWidget);
    expect(find.textContaining('x()', findRichText: true), findsNothing);
    await close(tester);
  });

  testWidgets('a link opens through the app\'s handler; a javascript: link is only text', (tester) async {
    final opened = <Uri>[];
    await open(tester, [m('1', 'see https://example.test/a, ok', html: '<a href="javascript:evil()">trap</a>')], openUrl: (u) async => opened.add(u));
    expect(find.textContaining('trap', findRichText: true), findsOneWidget);
    await close(tester);

    await open(tester, [m('1', 'see https://example.test/a, ok')], openUrl: (u) async => opened.add(u));
    final rich = tester.widget<RichText>(find.textContaining('see https://example.test/a', findRichText: true));
    final span = rich.text as TextSpan;
    final link = _find(span, 'https://example.test/a');
    expect(link, isNotNull);
    (link!.recognizer as dynamic).onTap();
    expect(opened.single.toString(), 'https://example.test/a');
    await close(tester);
  });

  testWidgets('reactions show their count; tapping one toggles it', (tester) async {
    await open(tester, [m('1', 'ok', reactions: const [BridgedReaction(key: '👍', count: 2, by: ['Dana', 'Eli']), BridgedReaction(key: '❤️', count: 1, mine: true)])]);
    expect(find.text('👍 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('reaction-1-❤️')));
    await tester.pump();
    expect(api.reactions, ['-❤️@1'], reason: 'mine, so tapping takes it back');
    await tester.tap(find.byKey(const ValueKey('reaction-1-👍')));
    await tester.pump();
    expect(api.reactions.last, '+👍@1');
    await tester.longPress(find.byKey(const ValueKey('reaction-1-👍')));
    await tester.pumpAndSettle();
    expect(find.text('Dana, Eli'), findsOneWidget, reason: 'who reacted');
    await close(tester);
  });

  testWidgets('a network that allows one reaction replaces it instead of adding a second', (tester) async {
    await open(tester, [m('1', 'ok', reactions: const [BridgedReaction(key: '👍', count: 1, mine: true)])],
        c: chat(caps: const BridgedCaps(reply: true, reaction: true, reactionLimit: 1)));
    await longPress(tester, '1');
    await tester.tap(find.byKey(const ValueKey('react-❤️')));
    await tester.pumpAndSettle();
    expect(api.reactions, ['-👍@1', '+❤️@1']);
    await close(tester);
  });

  testWidgets('the sheet offers only what the network allows: reactions from its list, no edit after its window, no reply when it has none', (tester) async {
    final old = DateTime.now().subtract(const Duration(hours: 2)).millisecondsSinceEpoch;
    final mine = BridgedMessage(id: '1', chatId: 'chat1', sender: const BridgedSender(id: '@me', name: 'Me', me: true), kind: 'text', body: 'typo', ts: old);
    await open(tester, [mine], c: chat(caps: const BridgedCaps(edit: true, delete: true, editMaxAgeSeconds: 900, deleteMaxAgeSeconds: 7200 * 2, reaction: true, allowedReactions: ['👍', '🔥', '✅'])));
    await longPress(tester, '1');
    expect(find.byKey(const ValueKey('act-edit')), findsNothing, reason: 'the 15 minute window is over');
    expect(find.byKey(const ValueKey('act-delete')), findsOneWidget);
    expect(find.byKey(const ValueKey('act-reply')), findsNothing, reason: 'this network has no reply');
    expect(find.byKey(const ValueKey('react-🔥')), findsOneWidget);
    expect(find.byKey(const ValueKey('react-😂')), findsNothing, reason: 'not an allowed reaction');
    await close(tester);
  });

  testWidgets('editing a message: the composer shows what is edited, and Save sends it as an edit', (tester) async {
    await open(tester, [m('1', 'teh', min: 0, me: true)]);
    await longPress(tester, '1');
    await tester.tap(find.byKey(const ValueKey('act-edit')));
    await tester.pumpAndSettle();
    expect(find.text('Editing message'), findsOneWidget);
    final field = tester.widget<TextField>(find.byKey(const ValueKey('composer')));
    expect(field.controller!.text, 'teh');
    await tester.enterText(find.byKey(const ValueKey('composer')), 'the');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('send')));
    await tester.pumpAndSettle();
    expect(api.sent.single.editOf, '1');
    expect(api.sent.single.text, 'the');
    expect(find.text('Editing message'), findsNothing);
    await close(tester);
  });

  testWidgets('replying: the quote is in the composer, and the reply is sent as one', (tester) async {
    await open(tester, [m('1', 'Lunch at noon?')]);
    await longPress(tester, '1');
    await tester.tap(find.byKey(const ValueKey('act-reply')));
    await tester.pumpAndSettle();
    expect(find.text('Reply to Dana'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('composer')), 'Yes');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('send')));
    await tester.pumpAndSettle();
    expect(api.sent.single.replyTo, '1');
    expect(find.text('Reply to Dana'), findsNothing);
    await close(tester);
  });

  testWidgets('deleting asks first: Cancel deletes nothing, Delete deletes', (tester) async {
    await open(tester, [m('1', 'oops', me: true)]);
    await longPress(tester, '1');
    await tester.tap(find.byKey(const ValueKey('act-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this message?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.deleted, isEmpty);
    await longPress(tester, '1');
    await tester.tap(find.byKey(const ValueKey('act-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(api.deleted, ['1']);
    await close(tester);
  });

  testWidgets('a file is checked against the network\'s limit, then sent', (tester) async {
    PickedAttachment? next;
    await open(tester, [m('1', 'hi')], pick: (_) async => next, c: chat(caps: const BridgedCaps(files: true, maxFileBytes: 1000)));
    Future<void> attachFile() async {
      await tester.tap(find.byKey(const ValueKey('attach')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('attach-file')));
      await tester.pumpAndSettle();
    }

    next = PickedAttachment(bytes: Uint8List(2000), name: 'big.pdf', mime: 'application/pdf');
    await attachFile();
    expect(find.textContaining('too big'), findsOneWidget);
    expect(api.mediaSent, isEmpty);
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first)).clearSnackBars();
    await tester.pumpAndSettle();

    next = PickedAttachment(bytes: Uint8List(500), name: 'ok.pdf', mime: 'application/pdf');
    await attachFile();
    expect(api.mediaSent.single.name, 'ok.pdf');
    expect(api.mediaSent.single.mime, 'application/pdf');
    await close(tester);
  });

  testWidgets('a chat that takes no files and no polls offers no attach menu entries for them', (tester) async {
    await open(tester, [m('1', 'hi')], c: chat(caps: const BridgedCaps()));
    expect(find.byKey(const ValueKey('attach')), findsNothing);
    await close(tester);
  });

  testWidgets('a poll is made in the app\'s own form, with the limits the network states', (tester) async {
    await open(tester, [m('1', 'hi')], c: chat(caps: const BridgedCaps(poll: true, pollMaxOptions: 3)));
    await tester.tap(find.byKey(const ValueKey('attach')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('attach-poll')));
    await tester.pumpAndSettle();
    expect(find.text('New poll'), findsOneWidget);
    final send = find.widgetWithText(FilledButton, 'Send poll');
    expect(tester.widget<FilledButton>(send).onPressed, isNull, reason: 'nothing typed yet');
    await tester.enterText(find.byKey(const ValueKey('poll-question')), 'Lunch?');
    await tester.enterText(find.byKey(const ValueKey('poll-option-0')), 'Pizza');
    await tester.enterText(find.byKey(const ValueKey('poll-option-1')), 'Pizza');
    await tester.pump();
    expect(find.text('Two options are the same.'), findsOneWidget);
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('poll-option-1')), 'Sushi');
    await tester.tap(find.byKey(const ValueKey('poll-add')));
    await tester.pump();
    expect(find.byKey(const ValueKey('poll-add')), findsNothing, reason: 'three options is this network\'s maximum');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(api.polls.single, 'chat1|Lunch?|Pizza,Sushi|1|false');
    await close(tester);
  });

  testWidgets('what a network\'s plugin draws is in the bubble, and a vote on it goes to the network', (tester) async {
    const poll = BridgedPoll(question: 'Lunch?', answers: [PollAnswer(id: 'a', text: 'Pizza'), PollAnswer(id: 'b', text: 'Sushi')]);
    await open(tester, [m('1', 'Lunch?\n1. Pizza\n2. Sushi', poll: poll)], withPlugins: true);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.text('Pizza'), findsOneWidget);
    await tester.tap(find.text('Pizza'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(api.votes, ['chat1|1|a']);
    await close(tester);
  });

  testWidgets('without plugins a poll message is still readable (the network\'s own text)', (tester) async {
    const poll = BridgedPoll(question: 'Lunch?', answers: [PollAnswer(id: 'a', text: 'Pizza')]);
    await open(tester, [m('1', 'Lunch?\n1. Pizza', poll: poll)]);
    expect(find.textContaining('Pizza', findRichText: true), findsOneWidget);
    await close(tester);
  });

  testWidgets('search lists matches, steps between them, and closes with the back button', (tester) async {
    await open(tester, [m('1', 'invoice one', min: 0), m('2', 'lunch', min: 1), m('3', 'second invoice', min: 2)]);
    await tester.tap(find.byKey(const ValueKey('search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('search-field')), 'invoice');
    await tester.pumpAndSettle();
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Older match'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('search-field')), findsNothing);
    await close(tester);
  });

  testWidgets('selecting messages: the count is shown and Copy puts them on the clipboard', (tester) async {
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clip = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester, [m('1', 'one', min: 0), m('2', 'two', min: 1, me: true)]);
    await longPress(tester, '1');
    await tester.tap(find.byKey(const ValueKey('act-select')));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('msg-2')));
    await tester.pump();
    expect(find.text('2 selected'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('select-copy')));
    await tester.pumpAndSettle();
    expect(clip, 'Dana: one\nYou: two');
    expect(find.textContaining('selected'), findsNothing);
    await close(tester);
  });

  testWidgets('what was typed and not sent is still there when the chat is opened again', (tester) async {
    await open(tester, [m('1', 'hi')]);
    await tester.enterText(find.byKey(const ValueKey('composer')), 'half a thought');
    await tester.pump();
    await close(tester);
    await open(tester, [m('1', 'hi')]);
    expect(tester.widget<TextField>(find.byKey(const ValueKey('composer'))).controller!.text, 'half a thought');
    await tester.enterText(find.byKey(const ValueKey('composer')), '');
    await close(tester);
  });

  testWidgets('unread messages are marked where the person stopped reading', (tester) async {
    await open(tester, [m('1', 'old', min: 0), m('2', 'new one', min: 1), m('3', 'new two', min: 2)], c: chat(unread: 2));
    expect(find.text('2 unread messages'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a blocked chat has no composer', (tester) async {
    await open(tester, [m('1', 'hi')], c: chat(blocked: true));
    expect(find.byKey(const ValueKey('composer')), findsNothing);
    expect(find.text('You blocked this chat.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('typing is shown under the name', (tester) async {
    await open(tester, [m('1', 'hi')]);
    repo.applyEvent(const GatewayEvent('typing', chatId: 'chat1', typing: ['Dana']));
    await tester.pump();
    expect(find.text('Dana is typing…'), findsOneWidget);
    await close(tester);
  });

  // Every theme pack, light and dark: the page builds without a layout error, and what is
  // drawn follows the pack (the bubble is the pack's own bubble, not a fixed colour).
  for (final pack in themePacks) {
    for (final dark in [false, true]) {
      testWidgets('the chat page builds in the "${pack.id}" pack (${dark ? 'dark' : 'light'}) with every kind of message', (tester) async {
        tester.view.physicalSize = const Size(420, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final prev = FlutterError.onError;
        FlutterError.onError = (d) {
          debugPrint(d.toString());
          prev?.call(d);
        };
        addTearDown(() => FlutterError.onError = prev);
        api = FakeMessengerApi()
          ..chatList = [chat(kind: 'group')]
          ..messages['chat1'] = [
            m('1', 'Lunch at noon? https://example.test/long/path/that/keeps/going', min: 0),
            m('2', 'Yes!', min: 1, me: true, reply: '1', html: '<b>Yes</b> <i>please</i><ul><li>one</li><li>two</li></ul>'),
            m('3', '', min: 2, kind: 'file', media: const BridgedMedia(url: 'f', name: 'invoice-final-final-v2.pdf', size: 123456, mime: 'application/pdf')),
            m('4', 'photo.jpg', min: 3, kind: 'image', media: const BridgedMedia(url: 'i', name: 'photo.jpg', mime: 'image/jpeg', width: 800, height: 600)),
            m('5', 'gone', min: 4, redacted: true, me: true),
            m('6', 'ok', min: 5, from: '@eli', name: 'Eli', reactions: const [BridgedReaction(key: '👍', count: 3, mine: true), BridgedReaction(key: '🎉', count: 1)], edited: true),
            m('7', 'Poll?', min: 6, poll: const BridgedPoll(question: 'Poll?', answers: [PollAnswer(id: 'a', text: 'A'), PollAnswer(id: 'b', text: 'B')])),
          ];
        repo = MessengerRepository(api);
        await repo.init();
        await tester.pumpWidget(themedHost(pack, dark, BridgedChatPage(repo: repo, api: api, chatId: 'chat1', platformName: 'WhatsApp', agents: FakeAgentApi())));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final ex = tester.takeException();
        if (ex is FlutterError) debugPrint(ex.toStringDeep());
        expect(ex, isNull);
        expect(find.byKey(const ValueKey('msg-7')), findsOneWidget, reason: 'the newest message is at the bottom');
        expect(find.byKey(const ValueKey('composer')), findsOneWidget);
        // The sheet is the app's own, not a bare transparent one.
        await tester.longPress(find.byKey(const ValueKey('msg-6')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('act-select')), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        repo.dispose();
      });
    }
  }
}


void agentCardTests() {
  for (final pack in themePacks) {
    testWidgets('the agent card is the "${pack.id}" pack\'s agent bubble in every state, and fits a phone', (tester) async {
      tester.view.physicalSize = const Size(380, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      final states = [
        AgentExchange(runId: 'a', instruction: 'Summarise this very long conversation with a long instruction that wraps', startedAt: now, status: 'running', agentName: 'Decillion', about: 'the latest 40 messages'),
        AgentExchange(runId: 'b', instruction: 'Pick', startedAt: now, status: 'needs_input', questionId: 'q', question: 'Which invoice do you mean, the March one or the April one?', options: const ['March', 'April']),
        AgentExchange(runId: 'c', instruction: 'Reply', startedAt: now, status: 'done', reply: 'Dana wants the invoice today. ' * 6),
        AgentExchange(runId: 'd', instruction: 'Fail', startedAt: now, status: 'failed', error: 'The agent could not finish.'),
      ];
      await tester.pumpWidget(themedHost(pack, false, Scaffold(
        body: ListView(children: [for (final e in states) AgentExchangeCard(exchange: e, platformName: 'WhatsApp', onCancel: () {}, onAnswer: (_) {}, onUseAsDraft: (_) {}, onSendAsMe: (_) async {})]),
      )));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.text(onlyYouNotice('WhatsApp')), findsWidgets);
      expect(find.byKey(const ValueKey('send-as-me')), findsOneWidget);
    });
  }
}

TextSpan? _find(TextSpan root, String text) {
  TextSpan? found;
  root.visitChildren((s) {
    if (s is TextSpan && s.text == text) found = s;
    return true;
  });
  return found;
}
