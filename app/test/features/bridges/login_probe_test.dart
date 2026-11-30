@TestOn('vm')
library;

import 'dart:io';

import 'package:aseman/src/core/network/api_client.dart';
import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/services/aseman_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Scratch probe: drives one platform's login through the real gateway and prints every step.
void main() {
  final node = Platform.environment['ASEMAN_REAL_NODE'] ?? '';
  final gateway = Platform.environment['ASEMAN_REAL_GATEWAY'] ?? '';
  final platform = Platform.environment['PROBE_PLATFORM'] ?? 'whatsapp';
  final flow = Platform.environment['PROBE_FLOW'] ?? 'phone';
  final input = Platform.environment['PROBE_INPUT'] ?? '+15551234567';
  final skip = node.isEmpty || gateway.isEmpty;

  test('probe $platform/$flow', skip: skip, timeout: const Timeout(Duration(minutes: 6)), () async {
    final client = AsemanApiClient(baseUrl: node);
    final handle = 'probe${DateTime.now().millisecondsSinceEpoch % 100000000}';
    await AsemanService(client).register(handle: handle, email: '$handle@example.test', password: 'correct horse battery 9');
    final gw = MessengerGateway(baseUrl: gateway, session: () => client.session);
    final ps = await gw.platforms();
    for (final p in ps) {
      // ignore: avoid_print
      print('PLATFORM ${p.id} state=${p.state} flows=${p.flows.map((f) => f.id).toList()}');
    }
    void show(LoginStep s) {
      // ignore: avoid_print
      print('STEP type=${s.type} id=${s.stepId} process=${s.processId} instr="${s.instructions}" fields=${s.fields.map((f) => '${f.id}:${f.type}').toList()} display=${s.display?.kind}:${s.display?.data}');
    }

    try {
      var step = await gw.startLogin(platform, flow);
      show(step);
      if (step.type == 'user_input') {
        step = await gw.loginStep(step.processId, step.stepId, 'user_input', {step.fields.first.id: input});
        show(step);
      }
      if (step.type == 'cookies') {
        step = await gw.loginStep(step.processId, step.stepId, 'cookies', const {}, paste: input);
        show(step);
      }
      final loops = int.tryParse(Platform.environment['PROBE_WAIT_LOOPS'] ?? '0') ?? 0;
      final t0 = DateTime.now();
      for (var i = 0; i < loops && step.type == 'display_and_wait'; i++) {
        step = await gw.loginStep(step.processId, step.stepId, 'display_and_wait', const {});
        // ignore: avoid_print
        print('  +${DateTime.now().difference(t0).inSeconds}s');
        show(step);
      }
      if (!step.done) await gw.cancelLogin(step.processId);
    } on GatewayException catch (e) {
      // ignore: avoid_print
      print('GATEWAY ERROR status=${e.status} code=${e.code} source=${e.source} message="${e.message}"');
    } catch (e, st) {
      // ignore: avoid_print
      print('OTHER ERROR $e\n$st');
    }
  });
}
