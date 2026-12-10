import 'package:flutter/material.dart';

/// A header that belongs to the scrollable content below it. On a phone a
/// page that stacks a title, section tabs and a search row above its list
/// leaves little room for the list; here the page hands that header to the
/// list instead, which scrolls it away with everything else.
///
/// A page that supports it wraps its body in a [ScrollHeaderScope]; a list
/// inside puts the header first with [withScrollHeader], and a loading, empty
/// or error state keeps it with [scrollHeaderPage].
class ScrollHeaderScope extends InheritedWidget {
  const ScrollHeaderScope({super.key, required this.header, required super.child});

  final Widget header;

  /// The nearest header, or null where the page keeps its header fixed.
  static Widget? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScrollHeaderScope>()?.header;

  @override
  bool updateShouldNotify(ScrollHeaderScope old) => true;
}

/// [children] with the page's scrolling header in front, when there is one.
List<Widget> withScrollHeader(BuildContext context, List<Widget> children) {
  final header = ScrollHeaderScope.maybeOf(context);
  return header == null ? children : [header, ...children];
}

/// A state with no list (loading, empty, failed) as a scrolling page that
/// still shows the header above it.
Widget scrollHeaderPage(BuildContext context, Widget page, {double height = 360}) {
  final header = ScrollHeaderScope.maybeOf(context);
  if (header == null) return page;
  return ListView(children: [header, SizedBox(height: height, child: page)]);
}

/// Only the page of the tab [controller] has selected. A page that scrolls as
/// a whole cannot also be swiped sideways, so it is swapped, not paged.
class SelectedTabPage extends StatelessWidget {
  const SelectedTabPage({super.key, required this.controller, required this.pages});

  final TabController controller;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final i = controller.index.clamp(0, pages.length - 1).toInt();
      return KeyedSubtree(key: ValueKey(i), child: pages[i]);
    },
  );
}
