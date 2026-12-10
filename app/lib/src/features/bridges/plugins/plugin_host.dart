import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/network/messenger_gateway.dart';
import '../../../data/models/messenger.dart';
import '../../../data/repositories/messenger_repository.dart';
import 'plugin_contract.dart';
import 'plugin_runtime.dart';

/// Loads the messenger plugins the server offers and asks them to draw messages.
///
/// A plugin is loaded at runtime, by hash: the app is told the hash of each, fetches the
/// code, and runs it only if the code is what the hash says. Each plugin runs in a runtime of
/// its own. A plugin that fails to load, throws or returns nonsense is skipped: the message is
/// drawn by the app's own renderer, which every message has anyway.
class MessengerPluginHost extends ChangeNotifier implements ChatSyncPlugins {
  MessengerPluginHost(this.api, {PluginRuntimeFactory? factory}) : _factory = factory ?? QuickJsPluginRuntime.boot;

  final MessengerApi api;
  final PluginRuntimeFactory _factory;
  final Map<String, _Loaded> _loaded = {};
  Future<void>? _loading;
  bool _disposed = false;

  @override
  Listenable get changes => this;

  /// Whether a loaded plugin draws messages of [network] (the generic one draws every network's).
  @override
  bool loadedFor(String network) => _loaded.values.any((l) => l.info.drawsFor(network));

  /// Plugin ids that are loaded, for tests and diagnostics.
  Iterable<String> get loadedIds => _loaded.keys;

  /// Why the last plugin that failed to load did.
  final Map<String, String> failures = {};

  /// Loads the plugins once. Safe to call from every screen.
  Future<void> ensureLoaded() => _loading ??= _load();

  /// Forgets what was loaded and loads again (after a sign-in, or a server change).
  Future<void> reload() async {
    final old = _loaded.values.toList();
    _loaded.clear();
    _cache.clear();
    _loading = null;
    for (final l in old) {
      unawaited(l.runtime.dispose());
    }
    await ensureLoaded();
  }

  Future<void> _load() async {
    final List<PluginInfo> offered;
    try {
      offered = await api.plugins();
    } catch (_) {
      // No gateway yet (not signed in), or an old one: every message is drawn by the app, and
      // the next screen to ask tries again.
      _loading = null;
      return;
    }
    for (final info in offered) {
      if (!info.hooks.contains('renderMessage') && !info.hooks.contains('composerActions') && !info.hooks.contains('onAction')) continue;
      try {
        final code = await api.pluginCode(info.id);
        // The hash is of the code. A code that is not what the server said it is, is not run.
        if (sha256.convert(utf8.encode(code)).toString() != info.hash) {
          failures[info.id] = appL10n.theCodeDoesNotMatchIts;
          continue;
        }
        final runtime = await _factory(info.id, code);
        if (_disposed) {
          await runtime.dispose();
          return;
        }
        _loaded[info.id] = _Loaded(info, runtime);
      } catch (e) {
        failures[info.id] = '$e';
      }
    }
    if (!_disposed) notifyListeners();
  }

  /// A plugin that throws (or whose runtime dies) draws nothing; it never takes a screen down.
  Future<Object?> _safeCall(_Loaded p, String fn, Map<String, dynamic> input) async {
    try {
      return await p.runtime.call(fn, input);
    } catch (e) {
      failures[p.info.id] = '$fn: $e';
      return null;
    }
  }

  /// The plugins that draw a message of [network]: the generic one first, the network's after.
  List<_Loaded> _forNetwork(String network) {
    final all = _loaded.values.where((l) => l.info.drawsFor(network)).toList();
    all.sort((a, b) {
      final ag = a.info.networks.contains('*') ? 0 : 1;
      final bg = b.info.networks.contains('*') ? 0 : 1;
      return ag != bg ? ag.compareTo(bg) : a.info.id.compareTo(b.info.id);
    });
    return all;
  }

  // What was drawn for a message, until it changes.
  final Map<String, PluginSlots?> _cache = {};

  String _key(BridgedMessage m, BridgedChat chat) => '${chat.platform}|${m.id}|${_revision(m)}';

  /// A number that changes when what a plugin might draw changes.
  static int _revision(BridgedMessage m) => Object.hash(
        m.body,
        m.html,
        m.edited,
        m.redacted,
        m.location,
        m.poll == null ? 0 : Object.hashAll([m.poll!.ended, m.poll!.voters, for (final a in m.poll!.answers) Object.hash(a.id, a.votes, a.mine)]),
        // What the bridge added, not only how many keys: an edit can change a value and keep the keys.
        m.native.isEmpty ? 0 : jsonEncode(m.native).hashCode,
      );

  /// What was already drawn for [m], without waiting. Null when it is not known yet (or there is nothing).
  PluginSlots? peek(BridgedMessage m, BridgedChat chat) => _cache[_key(m, chat)];

  bool known(BridgedMessage m, BridgedChat chat) => _cache.containsKey(_key(m, chat));

  /// Asks the plugins to draw [m]. Their answers are merged: the network's plugin over the generic one.
  Future<PluginSlots?> render(BridgedMessage m, BridgedChat chat) async {
    final key = _key(m, chat);
    if (_cache.containsKey(key)) return _cache[key];
    await ensureLoaded();
    PluginSlots? merged;
    final input = {'message': messageForPlugin(m), 'chat': chatForPlugin(chat)};
    for (final p in _forNetwork(chat.platform)) {
      if (!p.info.hooks.contains('renderMessage') || !p.info.capabilities.contains('messenger.render')) continue;
      final slots = PluginSlots.parse(await _safeCall(p, 'renderMessage', input));
      if (slots == null) continue;
      merged = merged == null ? slots : merged.over(slots);
    }
    if (_cache.length > 2000) _cache.clear();
    _cache[key] = merged;
    return merged;
  }

  /// Draws several messages ahead of the screen, so a list is built with them in place.
  Future<void> prefetch(Iterable<BridgedMessage> messages, BridgedChat chat) async {
    for (final m in messages) {
      await render(m, chat);
    }
  }

  /// What a plugin does when a person taps something it drew. Only actions the plugin's
  /// manifest asked the capability for are returned.
  Future<List<PluginAction>> act(String handler, Map<String, dynamic> data, BridgedMessage m, BridgedChat chat) async {
    await ensureLoaded();
    final out = <PluginAction>[];
    final input = {'handler': handler, 'data': data, 'message': messageForPlugin(m), 'chat': chatForPlugin(chat)};
    for (final p in _forNetwork(chat.platform).reversed) {
      // The network's plugin answers before the generic one; the first with something to do wins.
      if (!p.info.hooks.contains('onAction')) continue;
      final actions = parseActions(await _safeCall(p, 'onAction', input)).where((a) => p.info.capabilities.contains(a.capability)).toList();
      if (actions.isNotEmpty) {
        out.addAll(actions);
        break;
      }
    }
    return out;
  }

  /// The entries the plugins add to the attach menu of [chat].
  Future<List<ComposerEntry>> composerEntries(BridgedChat chat) async {
    await ensureLoaded();
    final out = <ComposerEntry>[];
    for (final p in _forNetwork(chat.platform)) {
      if (!p.info.hooks.contains('composerActions') || !p.info.capabilities.contains('messenger.composer')) continue;
      final entries = parseComposerEntries(await _safeCall(p, 'composerActions', {'chat': chatForPlugin(chat)}));
      out.addAll(entries.where((e) => p.info.capabilities.contains(e.action.capability)));
    }
    return out;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final l in _loaded.values) {
      unawaited(l.runtime.dispose());
    }
    _loaded.clear();
    super.dispose();
  }
}

class _Loaded {
  _Loaded(this.info, this.runtime);
  final PluginInfo info;
  final PluginRuntime runtime;
}
