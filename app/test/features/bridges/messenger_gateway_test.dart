import 'dart:convert';

import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/core/network/session_store.dart';
import 'package:aseman/src/data/models/messenger.dart';
import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// A real Ed25519 identity: 32-byte seed, then its public key (64 bytes in hex).
Future<Session> makeSession() async {
  final seed = List<int>.generate(32, (i) => i + 1);
  final pair = await Ed25519().newKeyPairFromSeed(seed);
  final pub = (await pair.extractPublicKey()).bytes;
  String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return Session(accountId: '0000000000000001abcdefabcdefabcd', handle: 'ada', token: 'bearer-token', privateKey: hex(seed) + hex(pub), publicKey: hex(pub));
}

http.Response json(int status, Object body) => http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

void main() {
  test('the proof is a valid Ed25519 signature of a signed whoami, as the node checks it', () async {
    final session = await makeSession();
    final gw = MessengerGateway(baseUrl: 'http://x', session: () => session, client: MockClient((_) async => json(200, {})));
    final proof = await gw.buildProof();
    expect(proof['authorization'], 'Bearer bearer-token');
    // The canonical payload the node (and the gateway's replay) verifies.
    final bodyHash = sha256.convert(utf8.encode('{}')).toString();
    final payload = 'POST\n/v1/auth/whoami\n${proof['nonce']}\n${proof['timestamp']}\n$bodyHash';
    final sig = [for (var i = 0; i < proof['signature']!.length; i += 2) int.parse(proof['signature']!.substring(i, i + 2), radix: 16)];
    final pub = [for (var i = 0; i < session.publicKey.length; i += 2) int.parse(session.publicKey.substring(i, i + 2), radix: 16)];
    final ok = await Ed25519().verify(utf8.encode(payload), signature: Signature(sig, publicKey: SimplePublicKey(pub, type: KeyPairType.ed25519)));
    expect(ok, isTrue);
    // Every proof is fresh: a nonce is never reused.
    expect((await gw.buildProof())['nonce'], isNot(proof['nonce']));
  });

  test('without a session there is no proof', () async {
    final gw = MessengerGateway(baseUrl: 'http://x', session: () => null, client: MockClient((_) async => json(200, {})));
    await expectLater(gw.buildProof(), throwsA(isA<GatewayException>().having((e) => e.code, 'code', 'unauthenticated')));
  });

  test('it signs in once and reuses the session, sending the proof only to /session', () async {
    final session = await makeSession();
    final seen = <String>[];
    final gw = MessengerGateway(
      baseUrl: 'http://x/',
      session: () => session,
      client: MockClient((req) async {
        seen.add('${req.method} ${req.url.path} ${req.headers['Authorization'] ?? '-'}');
        if (req.url.path == '/_aseman/v1/session') {
          final body = (jsonDecode(req.body) as Map).cast<String, dynamic>();
          expect((body['proof'] as Map).keys, containsAll(['authorization', 'nonce', 'timestamp', 'signature']));
          return json(200, {'token': 'gw-token', 'expires_at': DateTime.now().add(const Duration(minutes: 30)).toUtc().toIso8601String()});
        }
        return json(200, {'chats': <Object>[]});
      }),
    );
    await gw.chats();
    await gw.chats();
    expect(seen, ['POST /_aseman/v1/session -', 'GET /_aseman/v1/chats Bearer gw-token', 'GET /_aseman/v1/chats Bearer gw-token']);
  });

  test('an expired gateway session is renewed once and the call repeated', () async {
    final session = await makeSession();
    var signIns = 0, calls = 0;
    final gw = MessengerGateway(
      baseUrl: 'http://x',
      session: () => session,
      client: MockClient((req) async {
        if (req.url.path.endsWith('/session')) {
          signIns++;
          return json(200, {'token': 't$signIns', 'expires_at': DateTime.now().add(const Duration(hours: 1)).toUtc().toIso8601String()});
        }
        calls++;
        if (req.headers['Authorization'] == 'Bearer t1') return json(401, {'error': {'code': 'session_expired', 'message': 'expired'}});
        return json(200, {'platforms': <Object>[]});
      }),
    );
    expect(await gw.platforms(), isEmpty);
    expect(signIns, 2);
    expect(calls, 2);
  });

  test("a bridge's own error keeps its code and says so; other errors are mapped", () async {
    final session = await makeSession();
    final gw = MessengerGateway(
      baseUrl: 'http://x',
      session: () => session,
      client: MockClient((req) async {
        if (req.url.path.endsWith('/session')) return json(200, {'token': 't', 'expires_at': DateTime.now().add(const Duration(hours: 1)).toUtc().toIso8601String()});
        if (req.url.path.contains('/logins/start')) {
          return json(400, {'error': {'code': 'FI.MAU.TELEGRAM.PHONE_NUMBER_INVALID', 'message': 'That phone number is not valid', 'source': 'bridge'}});
        }
        return json(503, {'error': {'code': 'loading', 'message': 'still loading'}});
      }),
    );
    await expectLater(
      gw.startLogin('telegram', 'phone'),
      throwsA(isA<GatewayException>().having((e) => e.code, 'code', 'FI.MAU.TELEGRAM.PHONE_NUMBER_INVALID').having((e) => e.source, 'source', 'bridge').having((e) => e.message, 'message', 'That phone number is not valid')),
    );
    await expectLater(gw.chats(), throwsA(isA<GatewayException>().having((e) => e.status, 'status', 503)));
  });

  test('a server with no gateway is simply unavailable, never an error', () async {
    final session = await makeSession();
    for (final client in [
      MockClient((_) async => http.Response('not found', 404)),
      MockClient((_) async => throw http.ClientException('offline')),
      MockClient((_) async => http.Response('<html>', 200)),
    ]) {
      expect(await MessengerGateway(baseUrl: 'http://x', session: () => session, client: client).available(), isFalse);
    }
    final up = MessengerGateway(baseUrl: 'http://x', session: () => session, client: MockClient((_) async => json(200, {'status': 'ok', 'bridges': ['telegram']})));
    expect(await up.available(), isTrue);
  });

  test('the request bodies match what the gateway expects', () async {
    final session = await makeSession();
    final log = <String>[];
    final gw = MessengerGateway(
      baseUrl: 'http://x',
      session: () => session,
      client: MockClient((req) async {
        if (req.url.path.endsWith('/session')) return json(200, {'token': 't', 'expires_at': DateTime.now().add(const Duration(hours: 1)).toUtc().toIso8601String()});
        log.add('${req.method} ${req.url.path}${req.url.hasQuery ? '?${req.url.query}' : ''} ${req.body}');
        return json(200, {'event_id': r'$e1', 'step': {'process_id': 'telegram.P', 'step_id': 's', 'type': 'complete'}, 'platform': 'telegram', 'chat': {'id': 'c', 'platform': 'telegram'}, 'messages': <Object>[], 'next': ''});
      }),
    );
    await gw.send('chat1', 'hello', replyTo: r'$r', txn: 'tx-1');
    await gw.loginStep('telegram.P', 'step.one', 'user_input', {'code': '123'});
    await gw.react('chat1', r'$e', '👍', on: true);
    await gw.react('chat1', r'$e', '👍', on: false);
    await gw.setAgentAccess('chat1', true);
    await gw.history('chat1', before: 'tok', limit: 20);
    expect(log, [
      r'POST /_aseman/v1/chats/chat1/messages {"text":"hello","reply_to":"$r","txn":"tx-1"}',
      'POST /_aseman/v1/logins/telegram.P/step {"step_id":"step.one","type":"user_input","data":{"code":"123"}}',
      r'PUT /_aseman/v1/chats/chat1/messages/%24e/reactions/%F0%9F%91%8D {}',
      r'DELETE /_aseman/v1/chats/chat1/messages/%24e/reactions/%F0%9F%91%8D ',
      'PUT /_aseman/v1/chats/chat1/agent-access {"allow":true}',
      'GET /_aseman/v1/chats/chat1/messages?limit=20&before=tok ',
    ]);
  });

  test('a media URL carries the session so an image can load without headers', () async {
    final session = await makeSession();
    final gw = MessengerGateway(
      baseUrl: 'https://app.example.com',
      session: () => session,
      client: MockClient((_) async => json(200, {'token': 'tok123', 'expires_at': DateTime.now().add(const Duration(hours: 1)).toUtc().toIso8601String()})),
    );
    expect(await gw.mediaUrl('media/abc'), 'https://app.example.com/_aseman/v1/media/abc?token=tok123');
    expect(await gw.mediaUrl(''), '');
  });

  test('models read the unified shapes, tolerating what is missing', () {
    final p = MessengerPlatform.fromJson({
      'id': 'telegram', 'name': 'Telegram', 'state': 'up', 'support': 'supported',
      'start_chat': {'supported': true, 'kind': 'username', 'hint': '@username'},
      'flows': [{'id': 'phone', 'name': 'Phone Number'}],
      'logins': [{'id': 'L1', 'name': 'Ann', 'state': 'CONNECTED'}],
    });
    expect(p.isUp && p.canLogin, isTrue);
    expect(p.logins.single.platform, 'telegram');
    expect(p.logins.single.connected, isTrue);
    expect(MessengerPlatform.fromJson({'id': 'x'}).flows, isEmpty);

    final step = LoginStep.fromJson({
      'process_id': 'telegram.P', 'step_id': 's', 'type': 'user_input', 'instructions': 'hi',
      'fields': [{'id': 'f', 'type': 'select', 'name': 'Pick', 'options': [{'id': 'a', 'name': 'A'}]}],
    }, platform: 'telegram');
    expect(step.fields.single.options.single.id, 'a');
    final qr = LoginStep.fromJson({'process_id': 'p', 'step_id': 's', 'type': 'display_and_wait', 'display': {'kind': 'qr', 'data': '2@abc'}});
    expect(qr.display?.kind, 'qr');
    expect(LoginStep.fromJson({'type': 'complete', 'login_id': 'L9'}).done, isTrue);

    final snap = GatewayEvent.parse('snapshot', {'chats': [{'id': 'c1', 'platform': 'telegram', 'title': 'Dana', 'kind': 'dm'}]});
    expect(snap.snapshot?.single.title, 'Dana');
    final ev = GatewayEvent.parse('message', {'type': 'message', 'chat_id': 'c1', 'message': {'id': 'm', 'chat_id': 'c1', 'ts': 5, 'body': 'x', 'sender': {'me': true}}});
    expect(ev.message?.sender.me, isTrue);
    expect(BridgedChat.fromJson({'id': 'c', 'platform': 'x', 'kind': 'dm'}).title, 'Chat');
    expect(MessengerLogin.fromJson({'id': 'L', 'state': 'BAD_CREDENTIALS'}).needsAttention, isTrue);
  });

  group('a login step that takes a person\'s time', () {
    const stepJson = {
      'platform': 'whatsapp',
      'step': {'process_id': 'whatsapp.p1', 'step_id': 'code', 'type': 'complete'},
    };

    Future<MessengerGateway> gateway(Future<http.Response> Function(http.Request) onStep) async {
      final session = await makeSession();
      return MessengerGateway(
        baseUrl: 'http://x',
        session: () => session,
        client: MockClient((req) async {
          if (req.url.path.endsWith('/session')) {
            return json(200, {'token': 't', 'expires_at': DateTime.now().add(const Duration(hours: 1)).toUtc().toIso8601String()});
          }
          return onStep(req);
        }),
      );
    }

    test('"pending" answers are asked again until the step is done', () async {
      var asked = 0;
      final gw = await gateway((req) async {
        asked++;
        return asked < 4 ? json(202, {'pending': true}) : json(200, stepJson);
      });
      final step = await gw.loginStep('whatsapp.p1', 'code', 'display_and_wait', const {});
      expect(step.type, 'complete');
      expect(asked, 4);
    });

    test('a call lost on the way (a browser in the background) is made again, not shown as a failure', () async {
      var asked = 0;
      final gw = await gateway((req) async {
        asked++;
        if (asked <= 2) throw http.ClientException('Failed to fetch');
        return json(200, stepJson);
      });
      final step = await gw.loginStep('whatsapp.p1', 'code', 'display_and_wait', const {});
      expect(step.type, 'complete');
      expect(asked, 3);
    });

    test('a refusal from the bridge is not repeated: it is the answer', () async {
      var asked = 0;
      final gw = await gateway((req) async {
        asked++;
        return json(400, {'error': {'code': 'FI.MAU.WHATSAPP.LOGIN_TIMEOUT', 'message': 'Entering code or scanning QR timed out.', 'source': 'bridge'}});
      });
      await expectLater(gw.loginStep('whatsapp.p1', 'code', 'display_and_wait', const {}),
          throwsA(isA<GatewayException>().having((e) => e.source, 'source', 'bridge').having((e) => e.message, 'message', contains('timed out'))));
      expect(asked, 1);
    });

    test('leaving the login stops the waiting calls', () async {
      var asked = 0;
      late MessengerGateway gw;
      gw = await gateway((req) async {
        if (req.url.path.endsWith('/cancel')) return json(200, {'ok': true});
        asked++;
        if (asked == 2) await gw.cancelLogin('whatsapp.p1');
        return json(202, {'pending': true});
      });
      await expectLater(gw.loginStep('whatsapp.p1', 'code', 'display_and_wait', const {}), throwsA(isA<GatewayException>().having((e) => e.code, 'code', 'cancelled')));
      expect(asked, 2);
    });

    test('pasted cookies are sent as paste, with no values of their own', () async {
      late Map<String, dynamic> body;
      final gw = await gateway((req) async {
        body = (jsonDecode(req.body) as Map).cast<String, dynamic>();
        return json(200, stepJson);
      });
      await gw.loginStep('gmessages.p', 'google', 'cookies', const {}, paste: "curl 'https://x'");
      expect(body['paste'], "curl 'https://x'");
      expect(body['type'], 'cookies');
    });
  });
}
