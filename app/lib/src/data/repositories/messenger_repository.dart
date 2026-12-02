import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/messenger_gateway.dart';
import '../models/messenger.dart';

/// What the repository needs of the messenger plugins to sync chats when one is loaded. A plugin
/// host implements it; the repository never imports the host.
abstract interface class ChatSyncPlugins {
  /// Notifies when plugins finish loading (or load again).
  Listenable get changes;

  /// Starts loading the plugins (safe to call repeatedly).
  Future<void> ensureLoaded();

  /// Whether a loaded plugin draws messages of [network].
  bool loadedFor(String network);
}

/// The person's messengers: which networks are connected, their chats and the
/// messages of the chats they open. Everything comes from the gateway, in the
/// one shape every network shares.
class MessengerRepository extends ChangeNotifier {
  MessengerRepository(this.api,
      {this.pollEvery = const Duration(seconds: 4),
      this.messagePollEvery = const Duration(milliseconds: 2500),
      this.syncEvery = const Duration(seconds: 3),
      this.syncTries = 60});

  final MessengerApi api;
  final Duration pollEvery;
  final Duration messagePollEvery;

  /// How often a network whose chats are still arriving is asked again, and how many times.
  final Duration syncEvery;
  final int syncTries;

  /// null until the server has been asked; false when it has no gateway (the
  /// messenger features then do not appear at all).
  bool? available;
  List<MessengerPlatform> platforms = const [];
  List<BridgedChat> chats = const [];
  String? error;
  bool loadingChats = false;

  /// Where each network's chat list stands (its chats, and whether more are arriving).
  final Map<String, PlatformSync> syncState = {};

  /// Whether a network's chat list is still filling.
  bool isSyncing(String platform) => syncState[platform]?.syncing ?? _syncRunning.contains(platform);

  /// Whether any network's chat list is still filling.
  bool get anySyncing => syncState.values.any((s) => s.syncing) || _syncRunning.isNotEmpty;

  final Map<String, List<BridgedMessage>> _messages = {};
  final Map<String, String> _older = {};
  final Map<String, List<String>> _typing = {};
  final Set<String> _atStart = {};
  String? _watching;

  StreamSubscription<GatewayEvent>? _live;
  Timer? _chatPoll;
  Timer? _messagePoll;
  Timer? _retry;
  int _failures = 0;
  bool _liveOn = false;
  bool _disposed = false;

  /// Asks whether there is a gateway and, if so, loads the chats, finds the connected networks
  /// (each is read into the chat list) and starts the plugins.
  Future<void> init() async {
    available = await api.available();
    notifyListeners();
    if (available != true) return;
    unawaited(_plugins?.ensureLoaded());
    unawaited(refreshPlatforms());
    await refreshChats();
  }

  ChatSyncPlugins? _plugins;
  final Set<String> _syncRunning = {};
  final Set<String> _synced = {};

  /// Syncs a network's chat list whenever its plugin is loaded: a connected messenger's plugin
  /// coming up is the moment its chats are read into the Chats tab.
  void attachPlugins(ChatSyncPlugins plugins) {
    _plugins?.changes.removeListener(_pluginsChanged);
    _plugins = plugins;
    plugins.changes.addListener(_pluginsChanged);
  }

  void _pluginsChanged() {
    final plugins = _plugins;
    if (_disposed || available != true || plugins == null) return;
    for (final p in connectedPlatforms) {
      if (plugins.loadedFor(p.id)) unawaited(syncPlatform(p.id));
    }
  }

  /// Reads a connected network's chat list into the Chats tab and follows it until no more chats
  /// are arriving. Returns the last state the gateway reported (null when one is already running,
  /// or the network could not be asked).
  Future<PlatformSync?> syncPlatform(String platform) async {
    if (_disposed || available != true || !_syncRunning.add(platform)) return null;
    _notify();
    PlatformSync? last;
    try {
      for (var i = 0; i < syncTries && !_disposed; i++) {
        try {
          last = await api.syncPlatform(platform);
        } on GatewayException catch (e) {
          error = e.message;
          break;
        }
        syncState[platform] = last;
        _synced.add(platform);
        await refreshChats();
        if (!last.syncing) break;
        await Future<void>.delayed(syncEvery);
      }
    } finally {
      _syncRunning.remove(platform);
      _notify();
    }
    return last;
  }

  List<MessengerPlatform> get connectedPlatforms => [for (final p in platforms) if (p.logins.isNotEmpty) p];

  /// Whether at least one network has an account (so there is something to read).
  bool get hasAccounts => connectedPlatforms.isNotEmpty;

  Future<void> refreshPlatforms() async {
    try {
      platforms = await api.platforms();
      error = null;
    } on GatewayException catch (e) {
      error = e.message;
    }
    _notify();
    // A network that has just been connected (a login finished, or the app opened with one) has its
    // chat list read in; one that was disconnected is forgotten, so connecting it again reads it again.
    final connected = {for (final p in connectedPlatforms) p.id};
    _synced.removeWhere((id) => !connected.contains(id));
    syncState.removeWhere((id, _) => !connected.contains(id));
    for (final id in connected) {
      if (!_synced.contains(id)) unawaited(syncPlatform(id));
    }
  }

  Future<void> refreshChats() async {
    loadingChats = true;
    _notify();
    try {
      chats = _sorted(await api.chats());
      error = null;
    } on GatewayException catch (e) {
      error = e.message;
    } finally {
      loadingChats = false;
      _notify();
    }
  }

  BridgedChat? chat(String id) {
    for (final c in chats) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<BridgedMessage> messagesOf(String chatId) => _messages[chatId] ?? const [];
  List<String> typingIn(String chatId) => _typing[chatId] ?? const [];
  bool hasOlder(String chatId) => !(_atStart.contains(chatId)) && (_older[chatId] ?? '').isNotEmpty;

  /// Loads the newest messages of a chat and marks it read.
  Future<void> openChat(String chatId) async {
    try {
      final page = await api.history(chatId, limit: 40);
      _messages[chatId] = _merge(const [], page.messages);
      _older[chatId] = page.next;
      if (page.next.isEmpty) _atStart.add(chatId);
      error = null;
    } on GatewayException catch (e) {
      error = e.message;
    }
    _notify();
    unawaited(markRead(chatId));
  }

  Future<void> loadOlder(String chatId) async {
    final token = _older[chatId] ?? '';
    if (token.isEmpty || _atStart.contains(chatId)) return;
    try {
      final page = await api.history(chatId, before: token, limit: 40);
      _messages[chatId] = _merge(messagesOf(chatId), page.messages);
      _older[chatId] = page.next;
      if (page.next.isEmpty || page.messages.isEmpty) _atStart.add(chatId);
    } on GatewayException catch (e) {
      error = e.message;
    }
    _notify();
  }

  Future<void> markRead(String chatId) async {
    try {
      await api.markRead(chatId);
    } on GatewayException {
      // Not being able to mark it read is not worth interrupting anyone for.
    }
  }

  /// Sends a message to the network. Returns the new message's id.
  Future<String> send(String chatId, String text, {String replyTo = '', String editOf = ''}) async {
    final id = await api.send(chatId, text, replyTo: replyTo, editOf: editOf);
    // The stream will bring the message; the poll does when there is no stream.
    if (_liveSubscribed == false) unawaited(_syncMessages(chatId));
    return id;
  }

  Future<void> deleteMessage(String chatId, String eventId) async {
    await api.deleteMessage(chatId, eventId);
    if (_liveSubscribed == false) unawaited(_syncMessages(chatId));
  }

  Future<void> react(String chatId, String eventId, String key, {required bool on}) async {
    await api.react(chatId, eventId, key, on: on);
    if (_liveSubscribed == false) unawaited(_syncMessages(chatId));
  }

  /// Sends a file, a photo or a voice note. The message is read back at once, so it is on the
  /// screen without waiting for the stream.
  Future<String> sendMedia(String chatId, Uint8List bytes,
      {required String name, required String mime, String caption = '', String replyTo = '', bool voice = false, int width = 0, int height = 0, int durationMs = 0}) async {
    final id = await api.sendMedia(chatId, bytes,
        name: name, mime: mime, caption: caption, replyTo: replyTo, voice: voice, width: width, height: height, durationMs: durationMs);
    unawaited(_syncMessages(chatId));
    return id;
  }

  Future<String> startPoll(String chatId, {required String question, required List<String> answers, int maxSelections = 1, bool hidden = false}) async {
    final id = await api.startPoll(chatId, question: question, answers: answers, maxSelections: maxSelections, hidden: hidden);
    unawaited(_syncMessages(chatId));
    return id;
  }

  Future<void> vote(String chatId, String pollId, List<String> answers) async {
    await api.vote(chatId, pollId, answers);
    unawaited(_syncMessages(chatId));
  }

  /// Leaves a group. The chat is gone from the list as soon as the network let the person go.
  Future<GroupOutcome> leaveGroup(String chatId) async {
    final out = await api.leaveGroup(chatId);
    if (out.ok) {
      chats = [for (final c in chats) if (c.id != chatId) c];
      _messages.remove(chatId);
      _notify();
    }
    return out;
  }

  /// Opens a group the person just made: the chats are read again so it is in the list.
  Future<BridgedChat?> openCreated(NewGroup g) async {
    for (var i = 0; i < 6; i++) {
      await refreshChats();
      final c = chat(g.chatId);
      if (c != null) return c;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return null;
  }

  Future<void> setAgentAccess(String chatId, bool allow) async {
    final updated = await api.setAgentAccess(chatId, allow);
    chats = _sorted([for (final c in chats) c.id == chatId ? updated : c]);
    _notify();
  }

  // ── live ────────────────────────────────────────────────────────────────────

  bool? _liveSubscribed;

  /// Starts following changes: the gateway's event stream where the platform
  /// can read one, otherwise a gentle poll.
  int _liveUsers = 0;

  /// Follows changes for as long as at least one screen wants them: each screen
  /// that does calls this once and [releaseLive] when it goes away, and the
  /// stream or poll stops with the last of them.
  void retainLive() {
    _liveUsers++;
    startLive();
  }

  void releaseLive() {
    if (_liveUsers > 0) _liveUsers--;
    if (_liveUsers == 0) stopLive();
  }

  void startLive() {
    if (_liveOn || available != true) return;
    _liveOn = true;
    _connect();
  }

  void stopLive() {
    _liveOn = false;
    _live?.cancel();
    _live = null;
    _chatPoll?.cancel();
    _messagePoll?.cancel();
    _retry?.cancel();
    _liveSubscribed = null;
  }

  /// Follows one chat closely (the one on screen).
  void watch(String? chatId) {
    _watching = chatId;
    _messagePoll?.cancel();
    if (chatId != null && _liveSubscribed == false) {
      _messagePoll = Timer.periodic(messagePollEvery, (_) => _syncMessages(chatId));
    }
  }

  void _connect() {
    if (!_liveOn || _disposed) return;
    final Stream<GatewayEvent> stream;
    try {
      stream = api.events();
    } on UnsupportedError {
      _startPolling();
      return;
    }
    _liveSubscribed = true;
    _live = stream.listen(
      (e) {
        _failures = 0;
        _apply(e);
      },
      onError: (Object e, StackTrace _) {
        if (e is UnsupportedError) {
          _startPolling();
        } else {
          _reconnectLater();
        }
      },
      onDone: _reconnectLater,
      cancelOnError: true,
    );
  }

  void _reconnectLater() {
    _live = null;
    if (!_liveOn || _disposed) return;
    _failures++;
    final wait = Duration(seconds: _failures > 5 ? 30 : 1 << _failures);
    _retry?.cancel();
    _retry = Timer(wait, _connect);
  }

  void _startPolling() {
    _liveSubscribed = false;
    _live = null;
    _chatPoll?.cancel();
    _chatPoll = Timer.periodic(pollEvery, (_) => refreshChats());
    watch(_watching);
  }

  Future<void> _syncMessages(String chatId) async {
    try {
      final page = await api.history(chatId, limit: 30);
      _messages[chatId] = _merge(messagesOf(chatId), page.messages);
      _notify();
    } on GatewayException {
      // The next poll tries again.
    }
  }

  /// Applies one event of the stream. Public so tests can feed events.
  @visibleForTesting
  void applyEvent(GatewayEvent e) => _apply(e);

  void _apply(GatewayEvent e) {
    switch (e.type) {
      case 'snapshot':
        chats = _sorted(e.snapshot ?? const []);
      case 'chat':
        final c = e.chat;
        if (c != null) chats = _sorted([for (final x in chats) if (x.id != c.id) x, c]);
      case 'chat_remove':
        chats = [for (final c in chats) if (c.id != e.chatId) c];
        _messages.remove(e.chatId);
      case 'message' || 'message_update':
        final m = e.message;
        if (m != null && _messages.containsKey(m.chatId)) {
          _messages[m.chatId] = _merge(_messages[m.chatId]!, [m]);
        }
      case 'sync':
        if (e.platform.isNotEmpty) {
          syncState[e.platform] = PlatformSync(platform: e.platform, chats: e.count, syncing: e.state == 'syncing');
          // A list that has settled is read once more, so nothing that arrived during the burst is missed.
          if (e.state == 'idle') unawaited(refreshChats());
        }
      case 'typing':
        if (e.typing.isEmpty) {
          _typing.remove(e.chatId);
        } else {
          _typing[e.chatId] = e.typing;
        }
    }
    _notify();
  }

  static List<BridgedChat> _sorted(List<BridgedChat> list) =>
      [...list]..sort((a, b) => b.activityAt != a.activityAt ? b.activityAt.compareTo(a.activityAt) : a.title.compareTo(b.title));

  /// Folds [incoming] into [current]: a message with a known id replaces the
  /// old one (an edit, a reaction), a new one is placed by time.
  static List<BridgedMessage> _merge(List<BridgedMessage> current, List<BridgedMessage> incoming) {
    final byId = {for (final m in current) m.id: m};
    for (final m in incoming) {
      byId[m.id] = m;
    }
    return byId.values.toList()..sort((a, b) => a.ts != b.ts ? a.ts.compareTo(b.ts) : a.id.compareTo(b.id));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _plugins?.changes.removeListener(_pluginsChanged);
    stopLive();
    super.dispose();
  }
}
