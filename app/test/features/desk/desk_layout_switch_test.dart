// A narrow desk (a phone) switches between the widget grid and the free
// whiteboard the wide desktop desk shows; the choice is kept on the device.
import 'package:aseman/src/app_dependencies.dart';
import 'package:aseman/src/core/layout/split_pane.dart';
import 'package:aseman/src/features/desk/presentation/compact_desk.dart';
import 'package:aseman/src/features/desk/presentation/desk_controller.dart';
import 'package:aseman/src/features/desk/presentation/desk_dock.dart';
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
    expect(find.byKey(const ValueKey('board-fit')), findsOneWidget);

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

  /// A stand-in for the host's call button: 40 square, like the switch.
  const call = SizedBox(
    key: ValueKey('call'),
    width: 40,
    height: 40,
    child: Placeholder(),
  );

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('on a ${width.round()} px phone the board\'s bars sit in two '
        'rows, 16 from the edges and 8 apart', (tester) async {
      tester.view.physicalSize = Size(width, 740);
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
              trailing: call,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'nothing overflows');

      Rect at(String key) => tester.getRect(find.byKey(ValueKey(key)));
      final tools = at('board-toolbar-fit');
      final row = at('board-controls-row');
      final undo = at('board-undo');
      final fit = at('board-fit');
      final toggle = tester.getRect(layoutSwitch());
      final phone = at('call');

      // Every tool shows, and the bar sits 16 above the bottom.
      expect(tools.left, greaterThanOrEqualTo(16));
      expect(tools.right, lessThanOrEqualTo(width - 16));
      expect(tools.bottom, closeTo(740 - 16, .5));
      // The row of controls is 8 above it, from edge to edge less 16.
      expect(tools.top - row.bottom, closeTo(8, .5));
      expect(row.left, closeTo(16, .5));
      expect(row.right, closeTo(width - 16, .5));
      // Undo and zoom on the left, the switch then the call button on the
      // right, 8 apart, all on one line.
      expect(undo.left, greaterThanOrEqualTo(16));
      expect(undo.right, lessThan(fit.left));
      expect(toggle.left - fit.right, greaterThanOrEqualTo(8));
      expect(phone.left - toggle.right, closeTo(8, .5));
      expect(phone.right, closeTo(width - 16, .5));
      for (final r in [undo, fit, toggle]) {
        expect(r.center.dy, closeTo(phone.center.dy, .5));
      }
      // A phone zooms with two fingers: no − / +.
      expect(find.byKey(const ValueKey('board-zoom-in')), findsNothing);
      expect(find.byKey(const ValueKey('board-zoom-reset')), findsOneWidget);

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

  testWidgets('on a phone the grid\'s dock, switch and call button share '
      'one row', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (c, _) = fakeDesk([window('a', 't1', 0)]);
    addTearDown(c.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompactDesk(
            controller: c,
            windowContent: (context, w) => Text('content of ${w.id}'),
            pinPreview: (_) => const SizedBox.shrink(),
            layoutSwitch: const DeskLayoutSwitch(board: false),
            trailing: call,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final row = tester.getRect(find.byKey(const ValueKey('desk-controls-row')));
    final dock = tester.getRect(find.byType(DeskDock));
    final toggle = tester.getRect(layoutSwitch());
    final phone = tester.getRect(find.byKey(const ValueKey('call')));
    expect(row.bottom, closeTo(740 - 16, .5));
    expect(phone.right, closeTo(360 - 16, .5));
    expect(phone.left - toggle.right, closeTo(8, .5));
    expect(toggle.left - dock.right, greaterThanOrEqualTo(8));
    expect(dock.left, greaterThanOrEqualTo(16));
    for (final r in [dock, toggle]) {
      expect(r.center.dy, closeTo(phone.center.dy, .5));
    }
  });
}
