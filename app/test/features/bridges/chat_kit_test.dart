import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/features/bridges/plugins/chat_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'themed.dart';

const answers = [
  PollAnswer(id: 'a', text: 'Pizza', votes: 3),
  PollAnswer(id: 'b', text: 'Sushi', votes: 1, mine: true),
  PollAnswer(id: 'c', text: 'Tacos', votes: 0),
];

Widget host(Widget child, {bool dark = false}) => themedHost(themePacks.first, dark, Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(16), child: child))));

void main() {
  testWidgets('a single-choice poll votes on tap, and taking your own vote back sends none', (tester) async {
    final votes = <List<String>>[];
    await tester.pumpWidget(host(ChatPollView(question: 'Lunch?', answers: answers, voters: 4, onVote: votes.add)));
    expect(find.text('Lunch?'), findsOneWidget);
    expect(find.text('Select one'), findsOneWidget);
    expect(find.text('4 people voted'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('poll-option-a')));
    await tester.pump();
    expect(votes.last, ['a']);
    await tester.tap(find.byKey(const ValueKey('poll-option-a')));
    await tester.pump();
    expect(votes.last, isEmpty, reason: 'tapping the chosen option again takes the vote back');
  });

  testWidgets('a multiple-choice poll selects, stops at its limit, and votes with the button', (tester) async {
    final votes = <List<String>>[];
    await tester.pumpWidget(host(ChatPollView(question: 'Toppings', answers: [for (final a in answers) PollAnswer(id: a.id, text: a.text)], maxSelections: 2, onVote: votes.add)));
    expect(find.text('Select up to 2'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('poll-vote'))).onPressed, isNull, reason: 'nothing chosen yet');
    await tester.tap(find.byKey(const ValueKey('poll-option-a')));
    await tester.tap(find.byKey(const ValueKey('poll-option-b')));
    await tester.tap(find.byKey(const ValueKey('poll-option-c'))); // over the limit: not selected
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('poll-vote')));
    await tester.pump();
    expect(votes.single.toSet(), {'a', 'b'});
  });

  testWidgets('an ended poll shows its results and cannot be voted on; a hidden one keeps its counts back', (tester) async {
    final votes = <List<String>>[];
    await tester.pumpWidget(host(ChatPollView(question: 'q', answers: answers, voters: 4, ended: true, onVote: votes.add)));
    expect(find.text('Final results'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('poll-option-a')), warnIfMissed: false);
    expect(votes, isEmpty);

    await tester.pumpWidget(host(ChatPollView(question: 'q', answers: answers, disclosed: false, onVote: votes.add)));
    expect(find.text('Results are hidden until the poll ends'), findsOneWidget);
    expect(find.text('3'), findsNothing, reason: 'no counts while hidden');
  });

  testWidgets('a poll is read-only when the room\'s bridge does not take votes', (tester) async {
    final votes = <List<String>>[];
    await tester.pumpWidget(host(ChatPollView(question: 'q', answers: answers, canVote: false, onVote: votes.add)));
    await tester.tap(find.byKey(const ValueKey('poll-option-c')), warnIfMissed: false);
    expect(votes, isEmpty);
  });

  testWidgets('a plugin\'s tree is drawn by the engine and its events reach the host with the node\'s data', (tester) async {
    final events = <String>[];
    final node = {
      'type': 'Column',
      'children': [
        {'type': 'ChatTag', 'props': {'text': 'Business message', 'icon': 'storefront'}},
        {
          'type': 'ChatPoll',
          'props': {'question': 'Lunch?', 'answers': [for (final a in answers) {'id': a.id, 'text': a.text, 'votes': a.votes, 'mine': a.mine}], 'maxSelections': 1, 'voters': 4, 'disclosed': true, 'ended': false, 'canVote': true},
          'events': {'vote': 'vote'},
        },
        {'type': 'ChatCard', 'props': {'title': 'Dana', 'subtitle': '+1555', 'icon': 'contact_page', 'actions': [{'id': 'copy_phone', 'label': 'Copy number'}]}, 'events': {'action': 'contact_action'}},
        {'type': 'ChatLocation', 'props': {'lat': 52.52, 'lon': 13.405, 'title': 'Berlin'}, 'events': {'open': 'open_location'}},
      ],
    };
    await tester.pumpWidget(host(PluginNodeView(node: node, onEvent: (h, d) => events.add('$h:${d['answers'] ?? d['id'] ?? ''}'))));
    await tester.pump();
    expect(find.text('Business message'), findsOneWidget);
    expect(find.text('Lunch?'), findsOneWidget);
    expect(find.text('52.5200° N, 13.4050° E'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('poll-option-c')));
    await tester.tap(find.byKey(const ValueKey('card-action-copy_phone')));
    await tester.tap(find.text('Berlin'));
    await tester.pump();
    expect(events, ['vote:[c]', 'contact_action:copy_phone', 'open_location:']);
  });

  testWidgets('a node of a type nobody knows draws a small error and leaves the rest alone', (tester) async {
    await tester.pumpWidget(host(PluginNodeView(
      node: {'type': 'Column', 'children': [{'type': 'NoSuchWidget'}, {'type': 'ChatTag', 'props': {'text': 'Still here'}}]},
      onEvent: (_, __) {},
    )));
    await tester.pump();
    expect(find.text('Still here'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final pack in themePacks) {
    testWidgets('the poll, card, location and tag fit a phone in ${pack.id}, light and dark', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final dark in [false, true]) {
        await tester.pumpWidget(themedHost(pack, dark, Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: [
            const ChatTagView(text: 'Sent to you through a broadcast list', icon: 'campaign', tone: 'muted'),
            ChatPollView(question: 'A rather long question that has to wrap onto a second line, at a phone width', answers: answers, voters: 4, onVote: (_) {}),
            const ChatCardView(title: 'Invitation to a group', subtitle: 'Family and friends of the neighbourhood', icon: 'group_add', lines: ['Expires 2026-12-01 10:00 UTC']),
            const ChatLocationView(lat: -33.8688, lon: 151.2093, title: 'Sydney Opera House, Bennelong Point'),
            const ChatLinkPreviewView(url: 'https://example.com/a', title: 'A title', description: 'A description of the page'),
            const ChatBigView(text: '🎲', caption: 'Dice: 4'),
          ]),
        )));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '${pack.id} ${dark ? 'dark' : 'light'}');
      }
    });
  }
}
