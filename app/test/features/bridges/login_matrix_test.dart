@TestOn('vm')
library;

import 'dart:io';

import 'package:aseman/src/core/network/api_client.dart';
import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/services/aseman_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every login flow of every bridge that runs in the stack, started through the app's own client,
/// the gateway, nginx and the real bridge. It only starts logins (no account, no phone number is
/// used) and cancels each one. Skipped unless a stack is running:
///
///   ASEMAN_REAL_NODE=http://127.0.0.1:8080 ASEMAN_REAL_GATEWAY=http://127.0.0.1:10000
void main() {
  final node = Platform.environment['ASEMAN_REAL_NODE'] ?? '';
  final gateway = Platform.environment['ASEMAN_REAL_GATEWAY'] ?? '';
  final skip = node.isEmpty || gateway.isEmpty;

  test('every flow of every running bridge starts, and its first step is one the app can draw', skip: skip, timeout: const Timeout(Duration(minutes: 10)), () async {
    final client = AsemanApiClient(baseUrl: node);
    final handle = 'matrix${DateTime.now().millisecondsSinceEpoch % 100000000}';
    await AsemanService(client).register(handle: handle, email: '$handle@example.test', password: 'correct horse battery 9');
    final gw = MessengerGateway(baseUrl: gateway, session: () => client.session);

    final platforms = await gw.platforms();
    final rows = <String>[];
    final problems = <String>[];
    for (final p in platforms.where((p) => p.isUp)) {
      for (final f in p.flows) {
        final name = '${p.id}/${f.id}';
        try {
          final s = await gw.startLogin(p.id, f.id);
          String drawn;
          switch (s.type) {
            case 'user_input':
              drawn = 'form(${s.fields.map((x) => '${x.id}:${x.type}${x.type == 'select' ? '[${x.options.length}]' : ''}').join(', ')})';
              if (s.fields.isEmpty) problems.add('$name: a form with no fields');
              for (final x in s.fields) {
                if (x.type == 'select' && (x.options.isEmpty || x.options.any((o) => o.id.isEmpty))) problems.add('$name: select ${x.id} has no usable options');
              }
            case 'display_and_wait':
              drawn = 'show ${s.display?.kind}';
              if (s.display == null || s.display!.kind.isEmpty) problems.add('$name: nothing to show');
            case 'cookies':
              final c = s.cookies;
              drawn = 'web page ${c?.url} → paste [${c?.fields.where((x) => x.required).map((x) => x.id).join(', ')}]';
              if (c == null || c.url.isEmpty || c.fields.isEmpty) problems.add('$name: a web-page step with nothing to ask');
            default:
              drawn = 'UNHANDLED ${s.type}';
              problems.add('$name: step type ${s.type} is not drawn by the app');
          }
          rows.add('OK    $name -> $drawn');
          await gw.cancelLogin(s.processId);
        } on GatewayException catch (e) {
          // A refusal in the bridge's own words is an answer; the gateway's catch-all is not.
          final ours = e.code == 'internal' || e.message == 'something went wrong';
          rows.add('${ours ? 'FAIL' : 'ERR '}  $name -> ${e.status} ${e.code} [${e.source}] ${e.message}');
          if (ours) problems.add('$name: ${e.code} ${e.message}');
        }
      }
    }
    // ignore: avoid_print
    print('\n${rows.join('\n')}\n');
    expect(problems, isEmpty);
    expect(rows.where((r) => r.startsWith('OK')).length, greaterThan(15));
  });
}
