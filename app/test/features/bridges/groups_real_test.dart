@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:aseman/src/core/network/api_client.dart';
import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/services/aseman_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Group changes through a REAL bridge (mautrix-irc) and a real IRC server (Ergo): the gateway's
/// Matrix writes, the bridge's own answer (the message-send-status event) and the network's effect.
/// Needs the stack and an IRC server on 127.0.0.1:6667 with a "local" network in the bridge:
///
///   ASEMAN_REAL_NODE=http://127.0.0.1:8080 ASEMAN_REAL_GATEWAY=http://127.0.0.1:10000
void main() {
  final node = Platform.environment['ASEMAN_REAL_NODE'] ?? '';
  final gateway = Platform.environment['ASEMAN_REAL_GATEWAY'] ?? '';
  final skip = node.isEmpty || gateway.isEmpty;

  test('topic, members and leaving a real IRC channel', skip: skip, timeout: const Timeout(Duration(minutes: 5)), () async {
    final client = AsemanApiClient(baseUrl: node);
    final handle = 'grp${DateTime.now().millisecondsSinceEpoch % 100000000}';
    await AsemanService(client).register(handle: handle, email: '$handle@example.test', password: 'correct horse battery 9');
    final gw = MessengerGateway(baseUrl: gateway, session: () => client.session);
    final stamp = DateTime.now().millisecondsSinceEpoch % 1000000;
    final nick = 'as$stamp';
    final peerNick = 'p$stamp';

    var step = await gw.startLogin('irc', 'nick');
    step = await gw.loginStep(step.processId, step.stepId, 'user_input', {'network': 'local', 'nick': nick, 'credentials': ':'});
    expect(step.type, 'complete');
    MessengerLogin? login;
    for (var i = 0; i < 30 && login == null; i++) {
      final p = (await gw.platforms()).firstWhere((p) => p.id == 'irc');
      if (p.logins.isNotEmpty && p.logins.first.state == 'CONNECTED') login = p.logins.first;
      if (login == null) await Future<void>.delayed(const Duration(seconds: 1));
    }
    expect(login, isNotNull);

    // What the gateway says IRC lets be changed (from the connector's handlers), and that it cannot create groups.
    final irc = (await gw.platforms()).firstWhere((p) => p.id == 'irc');
    expect(irc.groups.topic, isTrue);
    expect(irc.groups.leave, isTrue);
    expect(irc.groups.rename, isFalse);
    expect((await gw.groupTypes('irc')).canCreate, isFalse);

    // A second person on the IRC network.
    final peer = await Socket.connect('127.0.0.1', 6667);
    final heard = <String>[];
    peer.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter()).listen((l) {
      heard.add(l);
      if (l.startsWith('PING')) peer.write('PONG${l.substring(4)}\r\n');
    });
    peer.write('NICK $peerNick\r\nUSER p 0 * :peer\r\n');
    await Future<void>.delayed(const Duration(seconds: 1));

    // Joining a channel is a bridge command (the app has no screen for it): said to the bridge's bot in a
    // room of its own, as a person's Matrix client would.
    final mx = _Matrix(Platform.environment['ASEMAN_REAL_SYNAPSE'] ?? 'http://127.0.0.1:8008', Platform.environment['ASEMAN_REAL_AS_TOKEN'] ?? '',
        '@aseman_${client.session!.accountId}:${Platform.environment['ASEMAN_REAL_SERVER'] ?? 'aseman.local'}');
    final mgmt = ((await mx.call('POST', '/_matrix/client/v3/createRoom', {'invite': [Platform.environment['ASEMAN_REAL_IRC_BOT']], 'is_direct': true, 'preset': 'trusted_private_chat'})) as Map)['room_id'];
    await Future<void>.delayed(const Duration(seconds: 3));
    Future<BridgedChat> join(String channel) async {
      await mx.call('PUT', '/_matrix/client/v3/rooms/$mgmt/send/m.room.message/${DateTime.now().microsecondsSinceEpoch}', {'msgtype': 'm.text', 'body': 'join local $channel'});
      for (var i = 0; i < 40; i++) {
        final c = (await gw.chats()).where((c) => c.platform == 'irc' && c.kind != 'dm' && c.title.contains(channel.substring(1))).firstOrNull;
        if (c != null) return c;
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      throw StateError('the channel $channel never appeared as a chat');
    }

    String members(GroupDetails g) => g.members.map((m) => '${m.name}${m.me ? '(me)' : ''}${m.admin ? '[admin]' : ''}').join(', ');

    // ── A: someone else made the channel, so the person is not an operator ───────────────────
    final a = '#a$stamp';
    peer.write('JOIN $a\r\n');
    await Future<void>.delayed(const Duration(seconds: 1));
    final chatA = await join(a);
    await Future<void>.delayed(const Duration(seconds: 6));
    var g = await gw.group(chatA.id);
    // ignore: avoid_print
    print('A members: ${members(g)}; can topic=${g.can.topic} rename=${g.can.rename} invite=${g.can.invite} kick=${g.can.kick} leave=${g.can.leave}');
    GatewayException? refused;
    try {
      await gw.editGroup(chatA.id, topic: 'mine now');
    } on GatewayException catch (e) {
      refused = e;
    }
    // ignore: avoid_print
    print('A topic by a non-operator: ${refused?.status} ${refused?.code} "${refused?.message}"');
    expect(g.members.any((m) => m.admin && !m.me), isTrue, reason: 'the channel\'s operator shows as an admin');
    expect(g.can.topic, isFalse, reason: 'the room\'s power levels say a plain member may not');
    expect(refused?.code, 'not_allowed_in_group');

    // ── B: the person made the channel (so IRC makes them its operator), then someone joined ──
    final b = '#b$stamp';
    final chatB = await join(b);
    await Future<void>.delayed(const Duration(seconds: 3));
    peer.write('JOIN $b\r\n');
    await Future<void>.delayed(const Duration(seconds: 6));
    g = await gw.group(chatB.id);
    // ignore: avoid_print
    print('B members: ${members(g)}; can topic=${g.can.topic} rename=${g.can.rename} invite=${g.can.invite} kick=${g.can.kick} leave=${g.can.leave}');
    final mark = heard.length;
    try {
      final o = await gw.editGroup(chatB.id, topic: 'plans for friday');
      // ignore: avoid_print
      print('B topic: ok=${o.ok} pending=${o.pending}');
    } on GatewayException catch (e) {
      // ignore: avoid_print
      print('B topic refused: ${e.status} ${e.code} "${e.message}"');
    }
    await Future<void>.delayed(const Duration(seconds: 2));
    // ignore: avoid_print
    print('B IRC saw: ${heard.skip(mark).where((l) => l.contains('TOPIC')).toList()}');
    g = await gw.group(chatB.id);
    // ignore: avoid_print
    print('B topic in the app: "${g.topic}"');
    expect(g.can.topic, isTrue);
    expect(heard.skip(mark).where((l) => l.contains('TOPIC') && l.contains('plans for friday')), isNotEmpty, reason: 'the topic reached the IRC network');
    expect(g.topic, 'plans for friday');
    expect(g.members.firstWhere((m) => m.me).admin, isTrue);

    // A change the bridge cannot do, sent the way a client would (the gateway itself refuses it first):
    // what the bridge says about it, in its own event.
    final ghostPeer = g.members.firstWhere((m) => !m.me).id;
    final room = (await mx.call('GET', '/_matrix/client/v3/joined_rooms', const <String, Object>{}) as Map)['joined_rooms'] as List;
    String? roomB;
    for (final r in room) {
      final name = await mx.call('GET', '/_matrix/client/v3/rooms/${Uri.encodeComponent('$r')}/state/m.room.name/', const <String, Object>{}).catchError((_) => <String, Object>{});
      if (name is Map && name['name'] == b) roomB = '$r';
    }
    expect(roomB, isNotNull);
    final kick = ((await mx.call('PUT', '/_matrix/client/v3/rooms/${Uri.encodeComponent(roomB!)}/state/m.room.member/${Uri.encodeComponent(ghostPeer)}', {'membership': 'leave'})) as Map)['event_id'];
    await Future<void>.delayed(const Duration(seconds: 4));
    final page = await mx.call('GET', '/_matrix/client/v3/rooms/${Uri.encodeComponent(roomB)}/messages?dir=b&limit=20', const <String, Object>{}) as Map;
    for (final e in page['chunk'] as List) {
      if (e is Map && e['type'] == 'com.beeper.message_send_status' && (e['content'] as Map)['m.relates_to']?['event_id'] == kick) {
        // ignore: avoid_print
        print('B real bridge status for a kick it cannot do: ${jsonEncode(e['content'])}');
      }
    }

    // ── leaving ───────────────────────────────────────────────────────────────────────────
    final before = heard.length;
    final o = await gw.leaveGroup(chatB.id);
    // ignore: avoid_print
    print('B leave: ok=${o.ok} pending=${o.pending}');
    for (var i = 0; i < 20 && !heard.skip(before).any((l) => l.contains(' PART $b')); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    // ignore: avoid_print
    print('B IRC saw on leave: ${heard.skip(before).where((l) => l.contains('PART')).toList()}');
    // ignore: avoid_print
    print('B still a chat: ${(await gw.chats()).any((c) => c.id == chatB.id)}');
    final names = heard.length;
    peer.write('NAMES $b\r\n');
    await Future<void>.delayed(const Duration(seconds: 2));
    // ignore: avoid_print
    print('B IRC channel members after leaving: ${heard.skip(names).where((l) => l.contains(' 353 ')).toList()}');
    expect(o.ok && o.unconfirmed, isTrue);
    expect(heard.skip(before).any((l) => l.contains(' PART $b')), isTrue, reason: 'leaving in the app is leaving on the network');
    expect(heard.skip(names).where((l) => l.contains(' 353 ')).join().contains(nick), isFalse);
    expect((await gw.chats()).any((c) => c.id == chatB.id), isFalse);
    peer.write('QUIT\r\n');
    await peer.close();
  });
}

class _Matrix {
  _Matrix(this.base, this.token, this.user);
  final String base, token, user;

  Future<Object?> call(String method, String path, Object body) async {
    final c = HttpClient();
    final req = await c.openUrl(method, Uri.parse('$base$path${path.contains('?') ? '&' : '?'}user_id=${Uri.encodeQueryComponent(user)}'));
    req.headers.set('Authorization', 'Bearer $token');
    if (method != 'GET') {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
    }
    final resp = await req.close();
    final text = await resp.transform(utf8.decoder).join();
    c.close();
    if (resp.statusCode >= 300) throw StateError('matrix ${resp.statusCode}: $text');
    return jsonDecode(text);
  }
}
