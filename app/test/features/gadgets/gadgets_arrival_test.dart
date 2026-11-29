import 'package:aseman/src/app_dependencies.dart';
import 'package:aseman/src/core/network/session_store.dart';
import 'package:aseman/src/features/gadgets/data/gadgets_api.dart';
import 'package:aseman/src/features/gadgets/presentation/gadgets_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fake_aseman_service.dart';

/// A node whose gadget list the test edits between refreshes.
class _Node {
  final gadgets = <Map<String, dynamic>>[];
  final asked = <String>[];

  late final api = GadgetsApi((namespace, action, body, {timeout}) async {
    asked.add('${body['space'] ?? ''}');
    final space = '${body['space'] ?? ''}';
    return {
      'gadgets': [
        for (final g in gadgets)
          if (g['scope'] == 'account' || g['space_id'] == space) g,
      ],
    };
  });
}

Map<String, dynamic> _gadget(
  String id, {
  String scope = 'account',
  String space = '',
  String placement = 'chat',
}) => {
  'id': id,
  'name': id,
  'scope': scope,
  'space_id': space,
  'placement': placement,
  'status': 'installed',
  'preview': '/v1/proxy/0123456789abcdef0123456789abcdef/',
  'entry': 'elpian/app.js',
};

void main() {
  late _Node node;
  late AppDependencies deps;
  late GadgetsController controller;

  setUp(() {
    node = _Node();
    deps = AppDependencies.withService(FakeAsemanService());
    deps.sessionController.setSession(
      const Session(
        accountId: 'me',
        handle: 'test',
        token: 'x',
        privateKey: '',
        publicKey: '',
      ),
    );
    controller = GadgetsController(deps, api: node.api);
    addTearDown(controller.dispose);
  });

  GadgetMode modeOf(String id) => controller.layoutOf(id).mode;

  test(
    'what already exists is restored docked, not thrown onto the screen',
    () async {
      node.gadgets.addAll([_gadget('old-universal'), _gadget('old-board')]);
      await controller.refresh(force: true);

      expect(modeOf('old-universal'), GadgetMode.docked);
      expect(modeOf('old-board'), GadgetMode.docked);
    },
  );

  test('a gadget made while the person is here floats open', () async {
    node.gadgets.add(_gadget('old'));
    await controller.refresh(force: true);

    // The assistant makes one; the next poll finds it.
    node.gadgets.add(_gadget('tracker'));
    await controller.refresh();

    expect(modeOf('tracker'), GadgetMode.open);
    expect(modeOf('old'), GadgetMode.docked);
  });

  test(
    'a person who minimised a gadget keeps it minimised across polls',
    () async {
      await controller.refresh(force: true);
      node.gadgets.add(_gadget('tracker'));
      await controller.refresh();
      expect(modeOf('tracker'), GadgetMode.open);

      controller.dock('tracker');
      await controller.refresh();
      await controller.refresh();

      expect(modeOf('tracker'), GadgetMode.docked);
    },
  );

  test(
    'the first look at a space restores it; later gadgets of it float',
    () async {
      node.gadgets.add(_gadget('board', scope: 'space', space: 'atlas'));
      await controller.refresh(force: true); // account only: space not asked
      expect(controller.gadgets, isEmpty);

      controller.attach(spaceId: 'atlas');
      await controller.refresh(force: true);
      expect(modeOf('board'), GadgetMode.docked);

      node.gadgets.add(_gadget('chart', scope: 'space', space: 'atlas'));
      await controller.refresh();
      expect(modeOf('chart'), GadgetMode.open);
    },
  );

  test('a space gadget that is its own page never floats', () async {
    controller.attach(spaceId: 'atlas');
    await controller.refresh(force: true);

    node.gadgets.add(
      _gadget('report', scope: 'space', space: 'atlas', placement: 'page'),
    );
    await controller.refresh();

    expect(modeOf('report'), GadgetMode.docked);
  });

  test(
    'a person signing in finds their gadgets restored, not newly arrived',
    () async {
      await controller.refresh(force: true);
      node.gadgets.add(_gadget('mine'));

      deps.sessionController.setSession(
        const Session(
          accountId: 'someone-else',
          handle: 'other',
          token: 'y',
          privateKey: '',
          publicKey: '',
        ),
      );
      await controller.refresh(force: true);

      expect(modeOf('mine'), GadgetMode.docked);
    },
  );
}
