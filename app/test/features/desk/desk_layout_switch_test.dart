// A narrow desk (a phone) switches between the widget grid and the free
// whiteboard the wide desktop desk shows; the choice is kept on the device.
import 'package:aseman/src/app_dependencies.dart';
import 'package:aseman/src/core/layout/split_pane.dart';
import 'package:aseman/src/features/desk/presentation/compact_desk.dart';
import 'package:aseman/src/features/desk/presentation/desk_controller.dart';
import 'package:aseman/src/features/desk/presentation/desk_layout_switch.dart';
import 'package:aseman/src/features/desk/presentation/floating_desk.dart';
import 'package:aseman/src/features/desk/presentation/free_desk.dart';
import 'package:aseman/src/features/messenger/presentation/dm_desk_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fake_aseman_service.dart';
import 'compact_desk_test.dart' show fakeDesk, window;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(PaneLayout.instance.reset);

  Future<DeskController> pumpPanel(
    WidgetTester tester, {
    required Size size,
    bool board = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (c, _) = fakeDesk(const []);
    addTearDown(c.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DmDeskPanel(
            dependencies: AppDependencies.withService(FakeAsemanService()),
            controller: c,
            spaceId: 's1',
            roomId: 'r1',
            title: 'Assistant',
            board: board,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return c;
  }

  Finder layoutSwitch() => find.byKey(const ValueKey('desk-layout-switch'));

  testWidgets('a phone desk switches between the grid and the whiteboard', (
    tester,
  ) async {
    await pumpPanel(tester, size: const Size(390, 844));
    expect(find.byType(CompactDesk), findsOneWidget);
    expect(find.byType(FreeDesk), findsNothing);
    expect(find.byTooltip('Show as whiteboard'), findsOneWidget);

    await tester.tap(layoutSwitch());
    await tester.pumpAndSettle();
    expect(find.byType(FreeDesk), findsOneWidget);
    expect(find.byType(CompactDesk), findsNothing);
    expect(DeskBoardMode.on, isTrue, reason: 'kept with the panes on the device');
    expect(find.byTooltip('Show as widget grid'), findsOneWidget);
    // The board's own tools come with it.
    expect(find.byKey(const ValueKey('board-tool-note')), findsOneWidget);
    expect(find.byKey(const ValueKey('board-zoom-in')), findsOneWidget);

    await tester.tap(layoutSwitch());
    await tester.pumpAndSettle();
    expect(find.byType(CompactDesk), findsOneWidget);
    expect(DeskBoardMode.on, isFalse);
  });

  testWidgets('a saved choice opens the phone desk on the whiteboard', (
    tester,
  ) async {
    DeskBoardMode.set(true);
    await pumpPanel(tester, size: const Size(390, 844));
    expect(find.byType(FreeDesk), findsOneWidget);
  });

  testWidgets('a wide desk offers no switch', (tester) async {
    DeskBoardMode.set(true);
    await pumpPanel(tester, size: const Size(1000, 800), board: true);
    expect(find.byType(FreeDesk), findsOneWidget);
    expect(layoutSwitch(), findsNothing);

    await pumpPanel(tester, size: const Size(1000, 800));
    expect(find.byType(FloatingDesk), findsOneWidget);
    expect(layoutSwitch(), findsNothing);
  });

  testWidgets('on a phone the board\'s bars sit in two rows that fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (c, _) = fakeDesk([window('a', 't1', 0)]);
    addTearDown(c.dispose);
    await tester.runAsync(() => c.refresh(force: true));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FreeDesk(
            controller: c,
            windowContent: (context, w) => Text('content of ${w.id}'),
            pinPreview: (_) => const SizedBox.shrink(),
            layoutSwitch: const DeskLayoutSwitch(board: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'nothing overflows');

    final tools = tester.getRect(
      find.byKey(const ValueKey('board-toolbar-fit')),
    );
    final undo = tester.getRect(find.byKey(const ValueKey('board-undo')));
    final fit = tester.getRect(find.byKey(const ValueKey('board-fit')));
    final toggle = tester.getRect(layoutSwitch());
    expect(tools.left, greaterThanOrEqualTo(0));
    expect(tools.right, lessThanOrEqualTo(360), reason: 'every tool shows');
    final apps = tester.getRect(find.byTooltip('Color for new things'));
    expect(apps.right, lessThanOrEqualTo(360));
    for (final r in [undo, fit, toggle]) {
      expect(r.bottom, lessThan(tools.top), reason: 'above the bar of tools');
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(360));
    }
    expect(undo.right, lessThan(fit.left), reason: 'undo and zoom apart');
    expect(fit.right, lessThanOrEqualTo(toggle.left));

    // The bar of tools still works: the note tool is picked.
    await tester.tap(find.byKey(const ValueKey('board-tool-note')));
    await tester.pump();
    final note = tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const ValueKey('board-tool-note')),
        matching: find.byType(IconButton),
      ),
    );
    expect(note.isSelected, isTrue);
  });
}
