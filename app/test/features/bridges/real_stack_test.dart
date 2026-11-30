@TestOn('vm')
library;

import 'dart:io';

import 'package:aseman/src/core/network/api_client.dart';
import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/repositories/agent_overlay_repository.dart';
import 'package:aseman/src/data/services/aseman_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// The whole path with nothing faked: this app's own request signing, a REAL
/// Decillion node, and the REAL Go gateway pointed at that node. Skipped unless
/// both are running:
///
///   ASEMAN_REAL_NODE=http://127.0.0.1:8080  ASEMAN_REAL_GATEWAY=http://127.0.0.1:18480
void main() {
  final node = Platform.environment['ASEMAN_REAL_NODE'] ?? '';
  final gateway = Platform.environment['ASEMAN_REAL_GATEWAY'] ?? '';
  final skip = node.isEmpty || gateway.isEmpty ? 'set ASEMAN_REAL_NODE and ASEMAN_REAL_GATEWAY to run against the real node and gateway' : false;

  test('a person signed in on a real node gets a gateway session and the platform list', skip: skip, () async {
    final client = AsemanApiClient(baseUrl: node);
    final service = AsemanService(client);
    final handle = 'real${DateTime.now().millisecondsSinceEpoch % 100000000}';
    final session = await service.register(handle: handle, email: '$handle@example.test', password: 'correct horse battery 9');
    expect(session.isLoggedIn, isTrue);

    final gw = MessengerGateway(baseUrl: gateway, session: () => client.session);
    expect(await gw.available(), isTrue);
    final platforms = await gw.platforms(); // proof → node → session → call
    expect(platforms.map((p) => p.id), containsAll(['telegram', 'whatsapp', 'signal', 'discord', 'imessage']));
    expect(platforms.firstWhere((p) => p.id == 'imessage').state, 'unsupported');
    // The real Telegram bridge runs in this stack: it answered provisioning and offered login flows.
    final telegram = platforms.firstWhere((p) => p.id == 'telegram');
    expect(telegram.state, 'up');
    expect(telegram.flows, isNotEmpty);
    expect(await gw.chats(), isEmpty);

    // A signed-out client cannot get in, and a replayed proof is refused by the node.
    final stranger = MessengerGateway(baseUrl: gateway, session: () => null);
    await expectLater(stranger.chats(), throwsA(isA<GatewayException>().having((e) => e.code, 'code', 'unauthenticated')));
    final proof = await gw.buildProof();
    final raw = HttpClient();
    Future<int> post() async {
      final req = await raw.postUrl(Uri.parse('$gateway/_aseman/v1/session'));
      req.headers.contentType = ContentType.json;
      req.write('{"proof":{"authorization":"${proof['authorization']}","nonce":"${proof['nonce']}","timestamp":"${proof['timestamp']}","signature":"${proof['signature']}"}}');
      final resp = await req.close();
      await resp.drain<void>();
      return resp.statusCode;
    }

    expect(await post(), 200);
    expect(await post(), 401, reason: 'the node refuses a nonce it has seen');
    raw.close();
  });

  test('the agent service actions work on the real node', skip: skip, () async {
    final client = AsemanApiClient(baseUrl: node);
    final service = AsemanService(client);
    final handle = 'agent${DateTime.now().millisecondsSinceEpoch % 100000000}';
    final me = await service.register(handle: handle, email: '$handle@example.test', password: 'correct horse battery 9');
    expect(me.isLoggedIn, isTrue);
    // Metered runs cost credits. Ask the way a person does and let the node's admin approve.
    final adminPassword = Platform.environment['ASEMAN_REAL_ADMIN_PASSWORD'] ?? '';
    if (adminPassword.isNotEmpty) {
      await client.call('finance', 'credit_request', body: {'reason': 'Trying the agent service from the messenger inbox'});
      final admin = AsemanApiClient(baseUrl: node);
      await AsemanService(admin).login(account: Platform.environment['ASEMAN_REAL_ADMIN_HANDLE'] ?? 'node-a', password: adminPassword);
      final mine = await client.call('finance', 'credit_requests_mine');
      final id = ((mine.body as Map)['requests'] as List).first['id'];
      await admin.call('finance', 'credit_request_resolve', body: {'id': id, 'status': 'approved', 'amount': 5000000, 'notify': false});
    }
    final api = DecillionAgentApi(service);

    final agents = await api.agents();
    expect(agents.first.id, 'brain');
    expect(agents.first.kind, 'brain');

    const chat = BridgedChat(id: 'Y2hhdC0x', platform: 'telegram', title: 'Dana', kind: 'dm');
    final context = agentContextFor(chat, 'Telegram', [
      BridgedMessage(id: r'$1', chatId: chat.id, sender: const BridgedSender(id: '@d', name: 'Dana'), kind: 'text', body: 'Send me the invoice today', ts: 1),
    ]);
    final key = 'messenger:telegram:${chat.id}';
    final run = await api.start(agent: 'brain', instruction: 'Summarise', threadKey: key, context: context);
    expect(run.runId, isNotEmpty);
    expect(run.status, anyOf('queued', 'running', 'failed'));
    final view = await api.run(run.runId);
    expect(view['run_id'], run.runId);
    expect(view['thread_key'], key);
    // What the person asked is kept in the thread; the supplied conversation is not.
    final thread = await api.thread(key);
    expect(thread.first.role, 'person');
    expect(thread.first.text, 'Summarise');
    expect(thread.map((l) => l.text).join(), isNot(contains('invoice')));
    await api.clear(key);
    await expectLater(api.thread(key), throwsA(anything));
  });
}
