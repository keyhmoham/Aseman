@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:aseman/src/core/network/api_client.dart';
import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/services/aseman_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// A login that COMPLETES on a real bridge (mautrix-irc against a local IRC server), then what a
/// person does next: the chat appears, a message goes out and reaches the network, and one comes
/// back. Needs the stack and an IRC server on 127.0.0.1:6667 with a "local" network in the bridge:
///
///   ASEMAN_REAL_NODE=http://127.0.0.1:8080 ASEMAN_REAL_GATEWAY=http://127.0.0.1:10000
void main() {
  final node = Platform.environment['ASEMAN_REAL_NODE'] ?? '';
  final gateway = Platform.environment['ASEMAN_REAL_GATEWAY'] ?? '';
  final skip = node.isEmpty || gateway.isEmpty;

  test('log in to IRC, open a chat, send and receive', skip: skip, timeout: const Timeout(Duration(minutes: 4)), () async {
    final client = AsemanApiClient(baseUrl: node);
    final handle = 'irc${DateTime.now().millisecondsSinceEpoch % 100000000}';
    await AsemanService(client).register(handle: handle, email: '$handle@example.test', password: 'correct horse battery 9');
    final gw = MessengerGateway(baseUrl: gateway, session: () => client.session);
    final nick = 'as${DateTime.now().millisecondsSinceEpoch % 1000000}';
    final peerNick = 'p${nick.substring(2)}'; // IRC nicks are at most 9 characters

    // ── the login, through the app's own client ──────────────────────────────
    var step = await gw.startLogin('irc', 'nick');
    expect(step.type, 'user_input');
    final network = step.fields.firstWhere((f) => f.id == 'network');
    expect(network.options.map((o) => o.id), contains('local'));
    step = await gw.loginStep(step.processId, step.stepId, 'user_input', {'network': 'local', 'nick': nick, 'credentials': ':'});
    expect(step.type, 'complete', reason: 'the login finishes');

    // ── it shows as connected ────────────────────────────────────────────────
    MessengerLogin? login;
    for (var i = 0; i < 30 && login == null; i++) {
      final p = (await gw.platforms()).firstWhere((p) => p.id == 'irc');
      if (p.logins.isNotEmpty && p.logins.first.state == 'CONNECTED') login = p.logins.first;
      if (login == null) await Future<void>.delayed(const Duration(seconds: 1));
    }
    expect(login, isNotNull, reason: 'the account is listed as connected');

    // ── another person on the IRC network ────────────────────────────────────
    final peer = await Socket.connect('127.0.0.1', 6667);
    final heard = <String>[];
    peer.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter()).listen((l) {
      heard.add(l);
      if (l.startsWith('PING')) peer.write('PONG${l.substring(4)}\r\n');
    });
    peer.write('NICK $peerNick\r\nUSER p 0 * :peer\r\n');
    await Future<void>.delayed(const Duration(seconds: 1));

    // ── open a chat with that person from the app ────────────────────────────────────────
    final chatId = await gw.startDm('irc', login!.id, 'local/$peerNick');
    BridgedChat? chat;
    for (var i = 0; i < 30 && chat == null; i++) {
      chat = (await gw.chats()).where((c) => c.id == chatId).firstOrNull;
      if (chat == null) await Future<void>.delayed(const Duration(seconds: 1));
    }
    expect(chat, isNotNull, reason: 'the chat appears in the chat list');
    // ignore: avoid_print
    print('CHAT title="${chat!.title}" platform=${chat.platform} kind=${chat.kind} caps=${chat.caps.reply}');
    expect(chat.platform, 'irc');

    // ── from the app to the network ──────────────────────────────────────────
    await Future<void>.delayed(const Duration(seconds: 8)); // the bridge's own IRC connection settles
    final sentId = await gw.send(chatId, 'hello from aseman');
    await Future<void>.delayed(const Duration(seconds: 2));
    // ignore: avoid_print
    print('SENT id=$sentId; history now: ${(await gw.history(chatId, limit: 30)).messages.map((m) => '${m.sender.name}${m.sender.me ? '(me)' : ''}:${m.body}').toList()}');
    for (var i = 0; i < 30 && !heard.any((l) => l.contains('PRIVMSG $peerNick :hello from aseman')); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    expect(heard.where((l) => l.contains('hello from aseman')), isNotEmpty, reason: 'the message reached the IRC network');

    // ── from the network to the app ──────────────────────────────────────────
    peer.write('PRIVMSG $nick :hello from irc\r\n');
    BridgedMessage? got;
    for (var i = 0; i < 40 && got == null; i++) {
      final page = await gw.history(chatId, limit: 30);
      got = page.messages.where((m) => m.body.contains('hello from irc')).firstOrNull;
      if (got == null) await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    expect(got, isNotNull, reason: 'the message from the network arrived in the app');
    expect(got!.sender.me, isFalse);
    peer.write('QUIT\r\n');
    await peer.close();
  });
}
