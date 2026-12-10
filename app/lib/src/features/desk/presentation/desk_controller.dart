import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../data/desk_api.dart';
import '../domain/desk_board.dart';
import '../domain/desk_models.dart';

/// The desk of the room on screen: what the node keeps (windows, pins) kept
/// in step by polling, changed optimistically by the person using it, plus
/// what is only this screen's (the tool shown alone, the pinned desk, a
/// maximized window, minimized windows).
class DeskController extends ChangeNotifier {
  DeskController(this.api, {this.pollEvery = const Duration(seconds: 3)});

  final DeskApi api;
  final Duration pollEvery;

  String _space = '';
  String _room = 'home';
  DeskState _state = DeskState.empty;
  bool _loaded = false;
  Object? error;

  /// The tool whose windows are gathered alone (the others hidden), if any.
  String? _focusTool;

  /// The pinned desk is open over the windows.
  bool _pinnedOpen = false;

  /// A window filling the visible desk for now.
  String? _maximized;

  /// Windows hidden to the dock on this screen (still open on the node).
  final Set<String> _minimized = {};

  /// Windows open as floating cards over the workspace (desktop). The phone
  /// board does not read this; a window stays on the widget grid either way.
  final Set<String> _presented = {};

  /// The whiteboard's undo and redo: what this person did to its items.
  final List<_ItemEdit> _undo = [];
  final List<_ItemEdit> _redo = [];
  static const _historyMax = 100;
  static final math.Random _random = math.Random.secure();

  int _pending = 0;
  int _interacting = 0;
  Timer? _poll;
  Timer? _viewportTimer;
  Size _reported = Size.zero;
  bool _reportedFree = false;
  bool _disposed = false;

  DeskState get state => _state;
  bool get loaded => _loaded;
  String get spaceId => _space;
  String get room => _room;
  String? get focusTool =>
      _state.windows.any((w) => w.tool == _focusTool) ? _focusTool : null;
  bool get pinnedOpen => _pinnedOpen;
  String? get maximized =>
      _state.windows.any((w) => w.id == _maximized) ? _maximized : null;

  /// Whether [id] is minimized to the dock on this screen.
  bool isMinimized(String id) =>
      _minimized.contains(id) && _state.windows.any((w) => w.id == id);

  /// Whether [id] is open as a floating card over the workspace.
  bool isPresented(String id) =>
      _presented.contains(id) && _state.windows.any((w) => w.id == id);

  /// Opens [id] as a floating card: back from the dock if it was minimized,
  /// and in front of the other cards.
  void present(String id) {
    if (!_state.windows.any((w) => w.id == id)) return;
    final wasMinimized = _minimized.remove(id);
    final added = _presented.add(id);
    if (wasMinimized || added) _notify();
    unawaited(raise(id));
  }

  /// Puts away the floating card of [id] on this screen. The window stays
  /// open on the node and on the widget board; only the card goes.
  void dismiss(String id) {
    var changed = false;
    if (_maximized == id) {
      _maximized = null;
      changed = true;
    }
    if (_presented.remove(id)) changed = true;
    if (changed) _notify();
  }

  /// Puts the floating card of [id] away so the dock can bring it back.
  /// The widget stays on the board; the card is not left in the gathered,
  /// non-draggable focus layout.
  void shelve(String id) {
    if (!_state.windows.any((w) => w.id == id)) return;
    var changed = false;
    if (_maximized == id) {
      _maximized = null;
      changed = true;
    }
    if (_presented.remove(id)) changed = true;
    if (_minimized.add(id)) changed = true;
    if (changed) _notify();
  }

  /// Shows the desk of [room] (a room id, or `home`) in [space].
  void attach(String space, String room) {
    room = room.isEmpty ? 'home' : room;
    if (space == _space && room == _room) return;
    _space = space;
    _room = room;
    _state = DeskState.empty;
    _loaded = false;
    _focusTool = null;
    _pinnedOpen = false;
    _maximized = null;
    _minimized.clear();
    _presented.clear();
    _undo.clear();
    _redo.clear();
    _reported = Size.zero;
    _poll?.cancel();
    _notify();
    if (space.isEmpty) return;
    unawaited(refresh(force: true));
    _poll = Timer.periodic(pollEvery, (_) => refresh());
  }

  /// Reads the desk again (what agents and other people changed). Skipped
  /// while this screen is changing it.
  Future<void> refresh({bool force = false}) async {
    if (_space.isEmpty || (!force && (_pending > 0 || _interacting > 0))) {
      return;
    }
    final space = _space, room = _room;
    try {
      final next = await api.get(space, room);
      if (space != _space || room != _room) return;
      if (_pending > 0 || (!force && _interacting > 0)) return;
      final changed = !_loaded || next.version != _state.version;
      _loaded = true;
      error = null;
      if (changed) {
        _state = next;
        _minimized.removeWhere((id) => !_state.windows.any((w) => w.id == id));
        _notify();
      }
    } catch (e) {
      if (!_loaded) {
        _loaded = true;
        error = e;
        _notify();
      }
    }
  }

  Future<List<String>> _send(
    List<Map<String, dynamic>> ops, {
    DeskState? optimistic,
  }) async {
    if (_space.isEmpty) return const [];
    if (optimistic != null) {
      _state = optimistic;
      _notify();
    }
    final space = _space, room = _room;
    _pending++;
    try {
      final (next, ids) = await api.update(space, room, ops);
      if (space == _space && room == _room && _pending == 1) {
        _state = next;
        error = null;
      }
      return ids;
    } catch (e) {
      error = e;
      _pending--;
      await refresh(force: true);
      _pending++;
      return const [];
    } finally {
      _pending--;
      _notify();
    }
  }

  /// A drag or resize is in progress: polls do not move things under the
  /// pointer.
  void beginInteraction() => _interacting++;
  void endInteraction() =>
      _interacting = _interacting > 0 ? _interacting - 1 : 0;

  int get _topZ => _state.windows.fold(0, (z, w) => w.z > z ? w.z : z);

  Future<String?> open(
    String tool, {
    String kind = '',
    String title = '',
    String microtool = '',
    Map<String, dynamic> args = const {},
    Rect? rect,
    Size? size,
    DeskCompact? compact,
  }) async {
    final ids = await _send([
      DeskOps.open(
        tool,
        compact: compact,
        kind: kind,
        title: title,
        microtool: microtool,
        args: args,
        rect: rect,
        size: size,
      ),
    ]);
    _focusTool = null;
    // A freshly opened window should be visible, not left minimized.
    for (final id in ids) {
      _minimized.remove(id);
    }
    return ids.isEmpty ? null : ids.first;
  }

  /// Opens a web page of the space (a preview gateway path,
  /// /v1/proxy/<id>/…) as a card window; [tool] is the tool it is a
  /// frontend of, if any.
  Future<String?> openPage(
    String page, {
    String tool = '',
    String title = '',
    Size? size,
  }) => open(
    tool,
    kind: webKind,
    args: {'page': page},
    title: title,
    size: size ?? const Size(720, 600),
  );

  /// Opens a file of the space's workspace (`/workspace/…`) as a card
  /// window, shown with the app's file viewer.
  Future<String?> openFile(String path, {String title = '', Size? size}) =>
      open(
        fileTool,
        kind: fileKind,
        args: {'path': path},
        title: title.isEmpty ? path.split('/').last : title,
        size: size ?? const Size(680, 620),
      );

  /// Opens a file shared in a chat or a post (a video to play) as a card
  /// window, shown with the app's media viewer.
  Future<String?> openSharedFile(
    String fileId, {
    String title = '',
    Size? size,
  }) => open(
    fileTool,
    kind: fileKind,
    args: {'file_id': fileId},
    title: title.isEmpty ? appL10n.file : title,
    size: size ?? const Size(720, 480),
  );

  /// Opens the project's computer, its desktop live, as a card window (the
  /// one already open is brought to the front).
  Future<String?> openComputer({Size? size}) => open(
    computerTool,
    kind: computerKind,
    title: appL10n.computer,
    size: size ?? const Size(960, 660),
  );

  Future<String?> openPin(DeskPin pin) => open(
    pin.tool,
    kind: pin.kind,
    title: pin.title,
    microtool: pin.microtool,
    args: pin.args,
    size: pin.size,
    compact: pin.compact,
  );

  Future<void> move(String id, Rect rect) => _send(
    [DeskOps.move(id, rect)],
    optimistic: _state.copyWith(
      windows: [
        for (final w in _state.windows) w.id == id ? w.copyWith(rect: rect) : w,
      ],
    ),
  );

  /// Moves window [id] on the phone board to index [order] (and gives it
  /// [shape] / [size]), at once here and then on the node.
  Future<void> arrange(String id, {int? order, String? shape, String? size}) {
    final board = _state.boardOrder;
    final w = board.where((x) => x.id == id).firstOrNull;
    if (w == null) return Future.value();
    final at = (order ?? board.indexOf(w)).clamp(0, board.length - 1);
    final next = [...board]
      ..remove(w)
      ..insert(at, w);
    final arranged = {
      for (var i = 0; i < next.length; i++)
        next[i].id: (next[i].compact ?? const DeskCompact()).copyWith(
          order: i,
          shape: next[i].id == id ? shape : null,
          size: next[i].id == id ? size : null,
        ),
    };
    return _send(
      [DeskOps.arrange(id, order: at, shape: shape, size: size)],
      optimistic: _state.copyWith(
        windows: [
          for (final x in _state.windows) x.copyWith(compact: arranged[x.id]),
        ],
      ),
    );
  }

  /// Brings a window to the front.
  Future<void> raise(String id) async {
    final top = _topZ;
    final w = _state.windows.where((w) => w.id == id).firstOrNull;
    if (w == null ||
        (w.z == top && _state.windows.where((x) => x.z == top).length == 1)) {
      return;
    }
    await _send(
      [DeskOps.focus(id)],
      optimistic: _state.copyWith(
        windows: [
          for (final x in _state.windows)
            x.id == id ? x.copyWith(z: top + 1) : x,
        ],
      ),
    );
  }

  Future<void> close(String id) {
    if (_maximized == id) _maximized = null;
    _minimized.remove(id);
    _presented.remove(id);
    return _send(
      [DeskOps.close(id)],
      optimistic: _state.copyWith(
        windows: _state.windows.where((w) => w.id != id).toList(),
      ),
    );
  }

  /// Closes every window of [tool] (the dock's close).
  Future<void> closeTool(String tool) {
    if (_focusTool == tool) _focusTool = null;
    _minimized.removeWhere(
      (id) => _state.windows.any((w) => w.id == id && w.tool == tool),
    );
    _presented.removeWhere(
      (id) => _state.windows.any((w) => w.id == id && w.tool == tool),
    );
    return _send(
      [DeskOps.closeTool(tool)],
      optimistic: _state.copyWith(
        windows: _state.windows.where((w) => w.tool != tool).toList(),
      ),
    );
  }

  /// Hides [id] to the dock on this screen without closing it on the node.
  void minimize(String id) {
    if (!_state.windows.any((w) => w.id == id)) return;
    if (_maximized == id) _maximized = null;
    if (_minimized.add(id)) _notify();
  }

  /// Brings a minimized window back onto the desk.
  void restore(String id) {
    if (_minimized.remove(id)) _notify();
  }

  /// Brings every minimized window of [tool] back onto the desk.
  void restoreTool(String tool) {
    final before = _minimized.length;
    _minimized.removeWhere(
      (id) => _state.windows.any((w) => w.id == id && w.tool == tool),
    );
    if (_minimized.length != before) _notify();
  }

  /// The pin keeping [w].
  bool _pins(DeskPin p, DeskWindow w) =>
      p.tool == w.tool &&
      p.microtool == w.microtool &&
      mapEquals(p.args, w.args);

  bool isPinned(DeskWindow w) => _state.pins.any((p) => _pins(p, w));

  Future<void> togglePin(DeskWindow w) {
    final pin = _state.pins.where((p) => _pins(p, w));
    if (pin.isNotEmpty) return unpin(pin.first.id);
    return _send([DeskOps.pin(w.id)]);
  }

  Future<void> unpin(String pinId) => _send(
    [DeskOps.unpin(pinId)],
    optimistic: _state.copyWith(
      pins: _state.pins.where((p) => p.id != pinId).toList(),
    ),
  );

  /// Shows only [tool]'s windows, gathered; the same tool again (or null)
  /// shows every window where it was. Tapping a tool with cards put away
  /// brings those cards back where they were and leaves them draggable:
  /// restore never gathers them.
  void focusOn(String? tool) {
    _pinnedOpen = false;
    _maximized = null;
    if (tool == null) {
      _focusTool = null;
      _notify();
      return;
    }
    final restoring = [
      for (final w in _state.windows)
        if (w.tool == tool && _minimized.contains(w.id)) w.id,
    ];
    if (restoring.isNotEmpty) {
      for (final id in restoring) {
        _minimized.remove(id);
        _presented.add(id);
      }
      _focusTool = null;
      _notify();
      unawaited(raise(restoring.last));
      return;
    }
    _focusTool = tool == _focusTool ? null : tool;
    _notify();
  }

  void setPinnedOpen(bool open) {
    _pinnedOpen = open;
    _notify();
  }

  void toggleMaximized(String id) {
    if (_maximized != id) _minimized.remove(id);
    _maximized = _maximized == id ? null : id;
    _notify();
  }

  /// The size of the desk on this screen, for agents to place windows in
  /// (sent when it settles). [free]: this screen shows the free whiteboard.
  void reportViewport(Size size, {bool free = false}) {
    if (_space.isEmpty || size.width < 200 || size.height < 200) return;
    if ((size.width - _reported.width).abs() < 8 &&
        (size.height - _reported.height).abs() < 8 &&
        free == _reportedFree) {
      return;
    }
    _viewportTimer?.cancel();
    _viewportTimer = Timer(const Duration(milliseconds: 700), () {
      _reported = size;
      _reportedFree = free;
      unawaited(
        api
            .update(_space, _room, [DeskOps.viewport(size, free: free)])
            .then((_) {}, onError: (_) {}),
      );
    });
  }

  // --- the whiteboard's items --------------------------------------------

  /// The front-most z of the windows and the items together.
  int get _topAll => _state.items.fold(_topZ, (z, i) => i.z > z ? i.z : z);

  DeskItem? itemById(String id) =>
      _state.items.where((i) => i.id == id).firstOrNull;

  /// A fresh id for an item made on this screen.
  String newItemId() => List.generate(
    12,
    (_) => _random.nextInt(16).toRadixString(16),
  ).join();

  /// Where the arrow end [e] lies: the middle of what it is stuck to, else
  /// its own point. [items] / [windows] default to the desk's.
  Offset? endPoint(DeskEnd e) {
    if (!e.stuck) return e.point;
    final item = itemById(e.ref);
    if (item != null && item.isBox) return item.rect.center;
    final w = _state.windows.where((w) => w.id == e.ref).firstOrNull;
    return w?.rect.center;
  }

  /// [items] with every arrow end that was stuck to [id] let go where [id]
  /// was (what the node does when something an arrow points at goes).
  List<DeskItem> _detached(List<DeskItem> items, String id) {
    final at = items.where((i) => i.id == id).firstOrNull?.rect.center ??
        _state.windows.where((w) => w.id == id).firstOrNull?.rect.center;
    if (at == null) return items;
    DeskEnd? free(DeskEnd? e) =>
        e != null && e.ref == id ? DeskEnd(point: at) : e;
    return [
      for (final i in items)
        i.isArrow && (i.from?.ref == id || i.to?.ref == id)
            ? i.copyWith(from: free(i.from), to: free(i.to))
            : i,
    ];
  }

  /// Applies [edit] here at once and on the node, and remembers it so it can
  /// be undone ([record] false while undoing or redoing).
  Future<void> _applyEdit(_ItemEdit edit, {bool record = true}) {
    final byId = {for (final i in _state.items) i.id: i};
    var z = _topAll;
    final ops = <Map<String, dynamic>>[];
    for (final c in edit.changes) {
      final before = byId[c.id];
      final after = c.after;
      if (after == null) {
        if (before != null) ops.add(DeskOps.itemRemove(c.id));
        byId.remove(c.id);
      } else if (before == null) {
        ops.add(DeskOps.itemAdd(after));
        byId[c.id] = after.copyWith(z: ++z);
      } else {
        ops.add(DeskOps.itemUpdate(c.id, after.toPatch()));
        byId[c.id] = after.copyWith(z: before.z);
      }
    }
    if (ops.isEmpty) return Future.value();
    if (record) {
      _undo.add(edit);
      if (_undo.length > _historyMax) _undo.removeAt(0);
      _redo.clear();
    }
    return _send(
      ops,
      optimistic: _state.copyWith(items: byId.values.toList()),
    );
  }

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  Future<void> undo() {
    if (_undo.isEmpty) return Future.value();
    final edit = _undo.removeLast();
    _redo.add(edit);
    return _applyEdit(edit.inverse, record: false);
  }

  Future<void> redo() {
    if (_redo.isEmpty) return Future.value();
    final edit = _redo.removeLast();
    _undo.add(edit);
    return _applyEdit(edit, record: false);
  }

  /// Puts [item] on the whiteboard (a fresh id when it has none) and returns
  /// its id at once; the node follows.
  String addItem(DeskItem item) {
    final id = item.id.isEmpty ? newItemId() : item.id;
    final made = DeskItem.fromJson({...item.toJson(), 'id': id});
    unawaited(_applyEdit(_ItemEdit([_Change(id, null, made)])));
    return id;
  }

  /// Several items at once (a paste, a duplicate), as one undo step.
  List<String> addItems(List<DeskItem> items) {
    final made = [
      for (final i in items)
        DeskItem.fromJson({...i.toJson(), 'id': newItemId()}),
    ];
    unawaited(
      _applyEdit(_ItemEdit([for (final i in made) _Change(i.id, null, i)])),
    );
    return [for (final i in made) i.id];
  }

  /// Sets each item to [next] (keyed by id); items that are not there or did
  /// not change are left alone. One undo step.
  Future<void> updateItems(Map<String, DeskItem> next) {
    final changes = <_Change>[];
    for (final e in next.entries) {
      final cur = itemById(e.key);
      if (cur == null || _same(cur, e.value)) continue;
      changes.add(_Change(e.key, cur, e.value));
    }
    return _applyEdit(_ItemEdit(changes));
  }

  Future<void> updateItem(DeskItem next) => updateItems({next.id: next});

  static bool _same(DeskItem a, DeskItem b) =>
      mapEquals(a.toJson(), b.toJson());

  /// Takes [ids] off the whiteboard; arrows stuck to them are let go where
  /// they were. One undo step.
  Future<void> removeItems(Iterable<String> ids) {
    final gone = ids.toSet();
    var items = [..._state.items];
    final changes = <_Change>[];
    for (final id in gone) {
      final item = itemById(id);
      if (item == null) continue;
      final next = _detached(items, id);
      for (var k = 0; k < next.length; k++) {
        if (!identical(next[k], items[k]) && !gone.contains(next[k].id)) {
          final prior = changes.where((c) => c.id == next[k].id).firstOrNull;
          if (prior != null) {
            changes[changes.indexOf(prior)] =
                _Change(prior.id, prior.before, next[k]);
          } else {
            changes.add(_Change(next[k].id, items[k], next[k]));
          }
        }
      }
      items = next;
      changes.add(_Change(id, item, null));
    }
    // Arrows first: they must be freed before the node removes the thing.
    changes.sort((a, b) => (a.after == null ? 1 : 0) - (b.after == null ? 1 : 0));
    return _applyEdit(_ItemEdit(changes));
  }

  /// Brings an item in front of the others.
  Future<void> frontItem(String id) {
    final item = itemById(id);
    if (item == null || item.z >= _topAll) return Future.value();
    return _send(
      [DeskOps.itemFront(id)],
      optimistic: _state.copyWith(
        items: [
          for (final i in _state.items) i.id == id ? i.copyWith(z: _topAll + 1) : i,
        ],
      ),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _poll?.cancel();
    _viewportTimer?.cancel();
    super.dispose();
  }
}

/// The desk of the room on screen, for widgets around it (the chat opens
/// pages agents share on it).
class DeskScope extends InheritedWidget {
  const DeskScope({super.key, required this.controller, required super.child});

  final DeskController controller;

  static DeskController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DeskScope>()?.controller;

  @override
  bool updateShouldNotify(DeskScope old) => old.controller != controller;
}

/// One item's change: [before] null is an add, [after] null a removal.
class _Change {
  const _Change(this.id, this.before, this.after);
  final String id;
  final DeskItem? before;
  final DeskItem? after;
}

/// What one person action did to the whiteboard, so it can be undone.
class _ItemEdit {
  const _ItemEdit(this.changes);
  final List<_Change> changes;

  /// The edit that undoes this one (its changes reversed, last first).
  _ItemEdit get inverse => _ItemEdit([
    for (final c in changes.reversed) _Change(c.id, c.after, c.before),
  ]);
}
