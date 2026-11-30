import 'dart:async';

import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/repositories/agent_overlay_repository.dart';
import 'package:aseman/src/features/bridges/agent_widgets.dart';
import 'package:aseman/src/features/bridges/login_flow_sheet.dart';
import 'package:aseman/src/features/bridges/new_messenger_chat.dart';
import 'package:aseman/src/shared/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'themed.dart';

/// Aseman's theme makes bare bottom sheets and dialogs transparent on purpose: a
/// sheet must be opened through the app's own helpers, which draw the glass.
/// Opened any other way, its text sits on the page's dimmed backdrop (what a
/// phone showed). This opens every prompt of the messenger features in every
/// theme and checks each one is drawn on the app's surface.
void main() {
  const platform = MessengerPlatform(
    id: 'whatsapp',
    name: 'WhatsApp',
    state: 'up',
    support: 'supported',
    flows: [LoginFlow(id: 'qr', name: 'QR code'), LoginFlow(id: 'phone', name: 'Pairing code')],
    startChat: StartChatInfo(supported: true, kind: 'phone', hint: 'Phone number', example: '+15551234567'),
    logins: [MessengerLogin(id: 'l1', name: 'me', state: 'CONNECTED')],
  );

  final prompts = <String, (String anchor, Future<void> Function(BuildContext, FakeMessengerApi) open)>{
    'login': ('CONNECT', (c, api) => showLoginFlow(c, api, platform)),
    'agent consent': ('Let your agents read this chat?', (c, api) => showAgentConsent(c, platformName: 'WhatsApp', chatTitle: 'Dana')),
    'ask an agent': ('Ask an agent', (c, api) => showAskAgentSheet(c, platformName: 'WhatsApp', agents: [const AgentChoice(id: 'brain', name: 'Decillion', kind: 'brain')])),
  };

  for (final pack in themePacks) {
    for (final dark in [false, true]) {
      for (final e in prompts.entries) {
        testWidgets('${e.key} is drawn on the app\'s surface: ${pack.id} ${dark ? 'dark' : 'light'}', (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final api = FakeMessengerApi()..steps.add(const LoginStep(processId: 'p', stepId: 's', type: 'display_and_wait', display: LoginDisplay(kind: 'qr', data: '2@x')));
          late BuildContext ctx;
          await tester.pumpWidget(themedHost(pack, dark, Builder(builder: (c) {
            ctx = c;
            return const SizedBox.expand();
          })));
          unawaited(e.value.$2(ctx, api));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 400));
          final text = find.textContaining(e.value.$1, findRichText: true);
          expect(text, findsWidgets, reason: 'the prompt opened');
          expect(find.ancestor(of: text.first, matching: find.byType(GlassSurface)), findsWidgets,
              reason: '${e.key} must sit on the app\'s glass, not on the transparent backdrop');
          // No overflow or layout error at a phone's width.
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }

  late BuildContext ctxHolder;
  for (final pack in themePacks.take(3)) {
    testWidgets('the new-chat form is drawn on the app\'s surface: ${pack.id}', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themedHost(pack, false, Builder(builder: (c) {
        ctxHolder = c;
        return const SizedBox.expand();
      })));
      unawaited(showNewMessengerChatForm(ctxHolder, const [platform]));
      await tester.pump(const Duration(milliseconds: 500));
      final text = find.text('New messenger chat');
      expect(text, findsWidgets);
      expect(find.ancestor(of: text.first, matching: find.byType(GlassSurface)), findsWidgets);
      await tester.pumpWidget(const SizedBox());
    });
  }
}

