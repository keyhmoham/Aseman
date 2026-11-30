import 'dart:async';
import 'dart:typed_data';

import 'package:aseman/src/core/network/messenger_gateway.dart';
import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/data/repositories/agent_overlay_repository.dart';

BridgedMessage msg(String id, String text, {int ts = 1, bool me = false, String chat = 'chat1', String name = 'Dana', String kind = 'text', bool redacted = false}) =>
    BridgedMessage(
      id: id,
      chatId: chat,
      sender: BridgedSender(id: me ? '@me' : '@dana', name: me ? 'Me' : name, me: me),
      kind: kind,
      body: text,
      ts: ts,
      redacted: redacted,
    );

BridgedChat chatOf({String id = 'chat1', String platform = 'telegram', String title = 'Dana', bool access = false, BridgedCaps caps = const BridgedCaps(reply: true, edit: true, reaction: true), int activity = 1, BridgedMessage? last}) =>
    BridgedChat(id: id, platform: platform, title: title, kind: 'dm', caps: caps, agentAccess: access, activityAt: activity, last: last);

/// A gateway that records what was asked of it. `send` is the one door to a
/// network, so tests count calls to it.
class FakeMessengerApi implements MessengerApi {
  bool isAvailable = true;
  List<MessengerPlatform> platformList = [];
  List<BridgedChat> chatList = [];
  Map<String, List<BridgedMessage>> messages = {};
  final sent = <({String chat, String text, String replyTo, String editOf})>[];
  final accessCalls = <({String chat, bool allow})>[];
  final loginCalls = <String>[];
  final cancelled = <String>[];
  final loggedOut = <String>[];
  final reactions = <String>[];
  final deleted = <String>[];
  final _events = StreamController<GatewayEvent>.broadcast();
  bool streaming = true;
  bool failSend = false;

  /// Steps handed out by startLogin / loginStep, in order.
  final List<Object> steps = [];

  /// When the script is empty a call waits here (a bridge holding a QR login open).
  final Completer<LoginStep> hold = Completer<LoginStep>();

  void emit(GatewayEvent e) => _events.add(e);

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<List<MessengerPlatform>> platforms() async => platformList;

  @override
  Future<LoginStep> startLogin(String platform, String flow) async {
    loginCalls.add('start:$platform:$flow');
    return _next();
  }

  @override
  Future<LoginStep> loginStep(String process, String stepId, String type, Map<String, dynamic> data, {String paste = ''}) async {
    loginCalls.add('step:$stepId:$type:${data.entries.map((e) => '${e.key}=${e.value}').join(',')}${paste.isEmpty ? '' : 'paste=$paste'}');
    return _next();
  }

  Future<LoginStep> _next() async {
    if (steps.isEmpty) return hold.future;
    final s = steps.removeAt(0);
    if (s is GatewayException) throw s;
    return s as LoginStep;
  }

  @override
  Future<void> cancelLogin(String process) async => cancelled.add(process);

  @override
  Future<void> logout(String platform, String loginId) async => loggedOut.add('$platform:$loginId');

  @override
  Future<List<BridgedChat>> chats() async => chatList;

  @override
  Future<({List<BridgedMessage> messages, String next})> history(String chatId, {String before = '', int limit = 40}) async =>
      (messages: messages[chatId] ?? const <BridgedMessage>[], next: '');

  @override
  Future<String> send(String chatId, String text, {String replyTo = '', String editOf = '', String txn = ''}) async {
    if (failSend) throw const GatewayException('too_large', 'That message is longer than this network allows.', status: 413);
    sent.add((chat: chatId, text: text, replyTo: replyTo, editOf: editOf));
    final id = '\$sent${sent.length}';
    messages.putIfAbsent(chatId, () => []).add(msg(id, text, ts: 1000 + sent.length, me: true, chat: chatId));
    return id;
  }

  @override
  Future<void> deleteMessage(String chatId, String eventId) async => deleted.add(eventId);

  @override
  Future<void> react(String chatId, String eventId, String key, {required bool on}) async => reactions.add('${on ? '+' : '-'}$key@$eventId');

  @override
  Future<void> markRead(String chatId) async {}

  @override
  Future<BridgedChat> setAgentAccess(String chatId, bool allow) async {
    accessCalls.add((chat: chatId, allow: allow));
    final i = chatList.indexWhere((c) => c.id == chatId);
    final old = chatList[i];
    final updated = chatOf(id: old.id, platform: old.platform, title: old.title, access: allow, caps: old.caps, activity: old.activityAt);
    chatList[i] = updated;
    return updated;
  }

  final votes = <String>[];
  final polls = <String>[];
  final mediaSent = <({String chat, String name, String mime, int size, String caption, bool voice})>[];
  List<PluginInfo> pluginList = [];
  final Map<String, String> pluginSources = {};

  @override
  Future<String> sendMedia(String chatId, Uint8List bytes,
      {required String name, required String mime, String caption = '', String replyTo = '', bool voice = false, int width = 0, int height = 0, int durationMs = 0}) async {
    mediaSent.add((chat: chatId, name: name, mime: mime, size: bytes.length, caption: caption, voice: voice));
    return '\$media${mediaSent.length}';
  }

  @override
  Future<String> startPoll(String chatId, {required String question, required List<String> answers, int maxSelections = 1, bool hidden = false}) async {
    polls.add('$chatId|$question|${answers.join(',')}|$maxSelections|$hidden');
    return '\$poll${polls.length}';
  }

  @override
  Future<void> vote(String chatId, String pollId, List<String> answers) async => votes.add('$chatId|$pollId|${answers.join(',')}');

  @override
  Future<List<PluginInfo>> plugins() async => pluginList;

  @override
  Future<String> pluginCode(String id) async => pluginSources[id] ?? (throw const GatewayException('plugin', 'no such plugin', status: 404));

  @override
  Future<String> startDm(String platform, String login, String identifier) async => 'chat1';

  @override
  Future<String> mediaUrl(String relative) async => 'http://example.test/$relative';

  @override
  String? mediaUrlNow(String relative) => relative.isEmpty ? null : 'http://example.test/$relative';

  @override
  Stream<GatewayEvent> events() {
    if (!streaming) throw UnsupportedError('no streams');
    return _events.stream;
  }
}

class FakeAgentApi implements AgentApi {
  final started = <Map<String, dynamic>>[];
  final cancelled = <String>[];
  final answers = <String>[];
  final cleared = <String>[];
  final List<Map<String, dynamic>> runScript = [];
  List<({String role, String text, DateTime at})> history = [];
  int _runs = 0;

  @override
  Future<List<AgentChoice>> agents() async => const [AgentChoice(id: 'brain', name: 'Decillion', kind: 'brain'), AgentChoice(id: 'a1', name: 'Researcher', kind: 'agent')];

  @override
  Future<({String runId, String status, String agentName})> start({
    required String agent,
    required String instruction,
    required String threadKey,
    required Map<String, dynamic> context,
    bool computer = true,
    bool memory = true,
    String submission = '',
  }) async {
    started.add({'agent': agent, 'instruction': instruction, 'thread_key': threadKey, 'context': context, 'computer': computer});
    return (runId: 'run-${++_runs}', status: 'queued', agentName: agent == 'brain' ? 'Decillion' : 'Researcher');
  }

  @override
  Future<Map<String, dynamic>> run(String runId) async => runScript.isEmpty ? {'status': 'done', 'reply': 'Dana wants the invoice today.'} : runScript.removeAt(0);

  @override
  Future<void> cancel(String runId) async => cancelled.add(runId);

  @override
  Future<void> answer(String runId, String questionId, String answer) async => answers.add('$runId/$questionId/$answer');

  @override
  Future<List<({String role, String text, DateTime at})>> thread(String key) async => history;

  @override
  Future<void> clear(String key) async => cleared.add(key);
}
