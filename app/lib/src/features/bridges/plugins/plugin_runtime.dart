import 'dart:async';
import 'dart:convert';

import '../../../elpian/vm/quickjs_vm.dart';
import 'plugin_contract.dart';

/// Runs one plugin's code headless and calls its functions: JSON in, JSON out. It has no
/// window, no network and no host calls (none are registered), so all a plugin can do is
/// compute an answer from what it is given.
abstract class PluginRuntime {
  /// Calls the plugin's function [fn] with [input]; null when it does not answer in the
  /// contract (it threw, took too long, or returned something that is not JSON).
  Future<Object?> call(String fn, Object? input);
  Future<void> dispose();
}

typedef PluginRuntimeFactory = Future<PluginRuntime> Function(String id, String code);

/// The runtime on the app's QuickJS: native on devices, WebAssembly on the web.
class QuickJsPluginRuntime implements PluginRuntime {
  QuickJsPluginRuntime._(this._vm);
  final QuickJsVm _vm;

  /// A call that takes longer than this is abandoned. (QuickJS cannot be interrupted from
  /// outside: a plugin that never returns is a plugin the operator must fix, which is why
  /// the gateway serves only the plugins built into it.)
  static const callTimeout = Duration(milliseconds: 400);

  static Future<PluginRuntime> boot(String id, String code) async {
    final vm = await QuickJsVm.fromCode('messenger-plugin-$id', code);
    await vm.run();
    return QuickJsPluginRuntime._(vm);
  }

  @override
  Future<Object?> call(String fn, Object? input) async {
    try {
      final out = await _vm.callFunctionWithInput(fn, jsonEncode(input)).timeout(callTimeout);
      return decodePluginAnswer(out);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> dispose() => _vm.dispose();
}
