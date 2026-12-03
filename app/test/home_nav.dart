import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// On the phone's Assistant tab the home tab pill is put away behind a
/// shortcut in the assistant's header. Pops it up, if it is put away, so a
/// test can tap a tab; elsewhere the pill is always there and this does
/// nothing.
Future<void> showHomeNav(WidgetTester tester) async {
  final shortcut = find.byKey(const ValueKey('assistant-home-nav'));
  if (shortcut.evaluate().isEmpty) return;
  if (tester.widget<IconButton>(shortcut).isSelected ?? false) return;
  await tester.tap(shortcut);
  await tester.pumpAndSettle();
}
