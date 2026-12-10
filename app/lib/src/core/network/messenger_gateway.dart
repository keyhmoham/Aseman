import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../../data/models/bale_pay.dart';
import '../../data/models/messenger.dart';
import '../l10n/l10n.dart';
import 'session_store.dart';
import 'signing.dart';

/// What the app asks of the messenger gateway. A fake stands in for it in tests.
abstract class MessengerApi {
  /// Whether this server has a messenger gateway at all. Never throws: a
  /// server without one (or an unreachable one) simply has no messengers.
  Future<bool> available();

  Future<List<MessengerPlatform>> platforms();
  Future<LoginStep> startLogin(String platform, String flow);

  /// Answers a step. [paste] is for a cookies step: what the person pasted (a cURL
  /// command, a JSON object or a Cookie header); the gateway reads it.
  Future<LoginStep> loginStep(String process, String stepId, String type, Map<String, dynamic> data, {String paste = ''});
  Future<void> cancelLogin(String process);
  Future<void> logout(String platform, String loginId);

  /// Reads a connected network's chat list into the person's chats (and says whether more
  /// are still arriving). Never writes to a chat.
  Future<PlatformSync> syncPlatform(String platform);

  Future<List<BridgedChat>> chats();
  Future<({List<BridgedMessage> messages, String next})> history(String chatId, {String before = '', int limit = 40});
  Future<String> send(String chatId, String text, {String replyTo = '', String editOf = '', String txn = ''});
  Future<void> deleteMessage(String chatId, String eventId);
  Future<void> react(String chatId, String eventId, String key, {required bool on});
  Future<void> markRead(String chatId);
  Future<BridgedChat> setAgentAccess(String chatId, bool allow);
  Future<String> startDm(String platform, String login, String identifier);

  /// Sends a file (a photo, a clip, a voice note) as a message. Returns the event id.
  Future<String> sendMedia(String chatId, Uint8List bytes,
      {required String name, required String mime, String caption = '', String replyTo = '', bool voice = false, int width = 0, int height = 0, int durationMs = 0});

  /// Starts a poll where the room's bridge takes them. Returns the event id.
  Future<String> startPoll(String chatId, {required String question, required List<String> answers, int maxSelections = 1, bool hidden = false});

  /// Sets the person's vote on a poll (no answers takes it back).
  Future<void> vote(String chatId, String pollId, List<String> answers);

  /// The messenger plugins the server offers, and one plugin's code.
  Future<List<PluginInfo>> plugins();
  Future<String> pluginCode(String id);

  // ── groups ──
  /// What groups [platform] can create (its bridge's own limits) and what it lets be changed.
  Future<GroupTypes> groupTypes(String platform);

  /// Who an identifier is on a network, to add them to a group.
  Future<PersonRef> resolvePerson(String platform, String login, String identifier);
  Future<List<PersonRef>> contacts(String platform, String login);
  Future<List<PersonRef>> searchPeople(String platform, String login, String query);

  /// Stores a picture for a group; returns its address (`mxc://`) to hand back.
  Future<String> uploadAvatar(Uint8List bytes, String mime);
  Future<NewGroup> createGroup({
    required String platform,
    required String login,
    required String type,
    required String name,
    String topic = '',
    String username = '',
    String avatarMxc = '',
    List<String> participants = const [],
    int disappearMs = 0,
  });
  Future<GroupDetails> group(String chatId);
  Future<GroupOutcome> editGroup(String chatId, {String? name, String? topic, String avatarMxc = ''});
  Future<GroupOutcome> addMember(String chatId, String user);
  Future<GroupOutcome> removeMember(String chatId, String user);
  Future<GroupOutcome> setRole(String chatId, String user, {required bool admin});
  Future<GroupOutcome> leaveGroup(String chatId);

  /// A URL a picture or file can be shown from (it carries the session).
  Future<String> mediaUrl(String relative);

  /// The same without waiting: null while there is no session to put in it (the
  /// caller shows initials and asks again once the chats have loaded).
  String? mediaUrlNow(String relative);

  // ── paying for credits through Bale ──
  /// Whether this server takes Bale payments and what it sells. Never throws: a
  /// server without them (or an unreachable one) is [BalePayInfo.off].
  Future<BalePayInfo> balePayInfo();

  /// Starts a payment for one of the server's packs. The price is the server's, not the app's.
  Future<BaleCheckout> balePayCheckout(String packId);
  Future<BalePayment> balePayStatus(String paymentId);

  /// Live changes. Throws [UnsupportedError] where streaming is not possible.
  Stream<GatewayEvent> events();
}

/// The messenger gateway of the server this app is served from
/// (`/_buddy/v1`). A person proves their Decillion identity once with a
/// signed `whoami` (see the gateway's identity package) and gets a short-lived
/// gateway session; nothing about the homeserver or the bridges reaches the app.
class MessengerGateway implements MessengerApi {
  MessengerGateway({required this.baseUrl, required Session? Function() session, http.Client? client})
      : _session = session,
        _http = client ?? http.Client();

  static const prefix = '/_buddy/v1';

  final String baseUrl;
  final Session? Function() _session;
  final http.Client _http;

  String? _token;
  DateTime _expires = DateTime.fromMillisecondsSinceEpoch(0);
  Future<String>? _opening;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$prefix$path').replace(queryParameters: query?.isEmpty ?? true ? null : query);

  /// The proof of identity: the headers of a signed `POST /v1/auth/whoami {}`.
  /// The gateway replays it once to the node, which checks the signature, the
  /// bearer token and that the nonce is fresh.
  Future<Map<String, String>> buildProof() async {
    final s = _session();
    if (s == null || !s.isLoggedIn) {
      throw GatewayException('unauthenticated', appL10n.signInFirst, status: 401);
    }
    final signed = await RequestSigner(s.privateKey).signRequest(method: 'POST', path: '/v1/auth/whoami', body: '{}');
    return {
      'authorization': 'Bearer ${s.token}',
      'nonce': signed[RequestSigner.headerNonce] ?? '',
      'timestamp': signed[RequestSigner.headerTimestamp] ?? '',
      'signature': signed[RequestSigner.headerSignature] ?? '',
    };
  }

  Future<String> _ensureToken({bool force = false}) {
    if (!force && _token != null && _expires.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      return Future.value(_token!);
    }
    // One sign-in at a time: a proof is single-use, so two at once would waste one.
    return _opening ??= _signIn().whenComplete(() => _opening = null);
  }

  Future<String> _signIn() async {
    final resp = await _raw('POST', '/session', body: {'proof': await buildProof()}, auth: false);
    final j = resp as Map<String, dynamic>;
    _token = j['token'] as String?;
    _expires = DateTime.tryParse('${j['expires_at']}') ?? DateTime.now().add(const Duration(minutes: 20));
    if (_token == null || _token!.isEmpty) {
      throw GatewayException('invalid_proof', appL10n.theServerGaveNoSession, status: 502);
    }
    return _token!;
  }

  /// Forgets the session (on sign-out).
  void reset() {
    _token = null;
    _expires = DateTime.fromMillisecondsSinceEpoch(0);
  }

  Future<Object?> _raw(String method, String path,
      {Map<String, String>? query, Object? body, bool auth = true, String? token, Map<String, String>? headers, List<int>? bytes}) async {
    final req = http.Request(method, _uri(path, query));
    req.headers['Accept'] = 'application/json';
    if (bytes != null) {
      req.bodyBytes = bytes;
    } else if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    if (headers != null) req.headers.addAll(headers);
    if (auth) req.headers['Authorization'] = 'Bearer ${token ?? await _ensureToken()}';
    final http.Response resp;
    try {
      resp = await http.Response.fromStream(await _http.send(req).timeout(const Duration(seconds: 70)));
    } on TimeoutException {
      throw GatewayException('timeout', appL10n.theServerDidNotAnswerIn2, status: 504);
    } on http.ClientException catch (e) {
      throw GatewayException('network', appL10n.networkError(e.message));
    }
    Object? decoded;
    if (resp.body.isNotEmpty) {
      try {
        decoded = jsonDecode(resp.body);
      } catch (_) {
        decoded = null;
      }
    }
    if (resp.statusCode >= 400) {
      final e = decoded is Map ? decoded['error'] : null;
      if (e is Map) {
        throw GatewayException('${e['code'] ?? 'error'}', '${e['message'] ?? resp.reasonPhrase ?? 'Error'}',
            status: resp.statusCode, source: '${e['source'] ?? ''}');
      }
      throw GatewayException('error', resp.reasonPhrase ?? appL10n.error, status: resp.statusCode);
    }
    return decoded;
  }

  /// A call with the session; one expired session is renewed and the call repeated.
  Future<Map<String, dynamic>> _call(String method, String path,
      {Map<String, String>? query, Object? body, Map<String, String>? headers, List<int>? bytes}) async {
    Future<Object?> once(bool force) async => _raw(method, path,
        query: query, body: body, headers: headers, bytes: bytes, token: await _ensureToken(force: force));
    Object? out;
    try {
      out = await once(false);
    } on GatewayException catch (e) {
      if (!e.isExpiredSession) rethrow;
      out = await once(true);
    }
    return out is Map ? out.cast<String, dynamic>() : <String, dynamic>{};
  }

  @override
  Future<bool> available() async {
    try {
      final r = await _raw('GET', '/health', auth: false);
      return r is Map && r['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<MessengerPlatform>> platforms() async {
    final j = await _call('GET', '/platforms');
    return [for (final p in (j['platforms'] as List? ?? const [])) if (p is Map) MessengerPlatform.fromJson(p.cast())];
  }

  @override
  Future<LoginStep> startLogin(String platform, String flow) async {
    final j = await _call('POST', '/logins/start', body: {'platform': platform, 'flow': flow});
    return LoginStep.fromJson((j['step'] as Map).cast(), platform: '${j['platform']}');
  }

  /// Logins the person left: their waiting calls stop at the next turn.
  final Set<String> _left = {};

  @override
  Future<LoginStep> loginStep(String process, String stepId, String type, Map<String, dynamic> data, {String paste = ''}) async {
    // A step can take as long as a person takes (typing a code into another app), so it is
    // asked for in short calls: the gateway answers "pending" and the same call is made again.
    // A call lost on the way (a phone's browser in the background, a proxy) is made again too:
    // the gateway keeps the step going and joins it.
    final deadline = DateTime.now().add(const Duration(minutes: 30));
    var lost = 0;
    while (true) {
      if (_left.contains(process)) throw GatewayException('cancelled', appL10n.theLoginWasStopped);
      try {
        final j = await _call('POST', '/logins/${Uri.encodeComponent(process)}/step',
            body: {'step_id': stepId, 'type': type, 'data': data, if (paste.isNotEmpty) 'paste': paste});
        lost = 0;
        if (j['pending'] == true) {
          if (DateTime.now().isAfter(deadline)) throw GatewayException('timeout', appL10n.thisTookTooLongStartAgain, status: 504);
          continue;
        }
        return LoginStep.fromJson((j['step'] as Map).cast(), platform: '${j['platform']}');
      } on GatewayException catch (e) {
        final lostCall = e.code == 'network' || (e.code == 'timeout' && e.status == 504 && e.message.startsWith('The server did not'));
        if (lostCall && lost < 8 && DateTime.now().isBefore(deadline)) {
          lost++;
          await Future<void>.delayed(Duration(milliseconds: 500 * lost));
          continue;
        }
        rethrow;
      }
    }
  }

  @override
  Future<void> cancelLogin(String process) async {
    _left.add(process);
    await _call('POST', '/logins/${Uri.encodeComponent(process)}/cancel', body: const {});
  }

  @override
  Future<void> logout(String platform, String loginId) async {
    await _call('DELETE', '/logins/${Uri.encodeComponent(platform)}/${Uri.encodeComponent(loginId)}');
  }

  @override
  Future<PlatformSync> syncPlatform(String platform) async {
    final j = await _call('POST', '/platforms/${Uri.encodeComponent(platform)}/sync');
    return PlatformSync.fromJson(j);
  }

  @override
  Future<List<BridgedChat>> chats() async {
    final j = await _call('GET', '/chats');
    return [for (final c in (j['chats'] as List? ?? const [])) if (c is Map) BridgedChat.fromJson(c.cast())];
  }

  @override
  Future<({List<BridgedMessage> messages, String next})> history(String chatId, {String before = '', int limit = 40}) async {
    final j = await _call('GET', '/chats/$chatId/messages', query: {'limit': '$limit', if (before.isNotEmpty) 'before': before});
    return (
      messages: [for (final m in (j['messages'] as List? ?? const [])) if (m is Map) BridgedMessage.fromJson(m.cast())],
      next: '${j['next'] ?? ''}',
    );
  }

  @override
  Future<String> send(String chatId, String text, {String replyTo = '', String editOf = '', String txn = ''}) async {
    final j = await _call('POST', '/chats/$chatId/messages', body: {
      'text': text,
      if (replyTo.isNotEmpty) 'reply_to': replyTo,
      if (editOf.isNotEmpty) 'edit_of': editOf,
      if (txn.isNotEmpty) 'txn': txn,
    });
    return '${j['event_id']}';
  }

  @override
  Future<void> deleteMessage(String chatId, String eventId) async {
    await _call('DELETE', '/chats/$chatId/messages/${Uri.encodeComponent(eventId)}');
  }

  @override
  Future<void> react(String chatId, String eventId, String key, {required bool on}) async {
    final path = '/chats/$chatId/messages/${Uri.encodeComponent(eventId)}/reactions/${Uri.encodeComponent(key)}';
    await _call(on ? 'PUT' : 'DELETE', path, body: on ? const {} : null);
  }

  @override
  Future<String> sendMedia(String chatId, Uint8List bytes,
      {required String name, required String mime, String caption = '', String replyTo = '', bool voice = false, int width = 0, int height = 0, int durationMs = 0}) async {
    final j = await _call('POST', '/chats/$chatId/media', bytes: bytes, headers: {'Content-Type': mime}, query: {
      'name': name,
      if (caption.isNotEmpty) 'caption': caption,
      if (replyTo.isNotEmpty) 'reply_to': replyTo,
      if (voice) 'voice': '1',
      if (width > 0) 'w': '$width',
      if (height > 0) 'h': '$height',
      if (durationMs > 0) 'duration_ms': '$durationMs',
    });
    return '${j['event_id'] ?? ''}';
  }

  @override
  Future<String> startPoll(String chatId, {required String question, required List<String> answers, int maxSelections = 1, bool hidden = false}) async {
    final j = await _call('POST', '/chats/$chatId/polls', body: {'question': question, 'answers': answers, 'max_selections': maxSelections, 'hidden': hidden});
    return '${j['id'] ?? ''}';
  }

  @override
  Future<void> vote(String chatId, String pollId, List<String> answers) async {
    await _call('PUT', '/chats/$chatId/polls/${Uri.encodeComponent(pollId)}/vote', body: {'answers': answers});
  }

  @override
  Future<List<PluginInfo>> plugins() async {
    final j = await _call('GET', '/plugins');
    return [for (final p in (j['plugins'] as List? ?? const [])) if (p is Map) PluginInfo.fromJson(p.cast())];
  }

  @override
  Future<String> pluginCode(String id) async {
    final token = await _ensureToken();
    final resp = await _http.get(_uri('/plugins/${Uri.encodeComponent(id)}/main.js'), headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 30));
    if (resp.statusCode != 200) {
      throw GatewayException('plugin', appL10n.thePluginCouldNotBeLoaded(id), status: resp.statusCode);
    }
    return resp.body;
  }

  @override
  Future<void> markRead(String chatId) async {
    await _call('PUT', '/chats/$chatId/read', body: const {});
  }

  @override
  Future<BridgedChat> setAgentAccess(String chatId, bool allow) async {
    final j = await _call('PUT', '/chats/$chatId/agent-access', body: {'allow': allow});
    return BridgedChat.fromJson((j['chat'] as Map).cast());
  }

  @override
  Future<String> startDm(String platform, String login, String identifier) async {
    final j = await _call('POST', '/chats/dm', body: {'platform': platform, 'login': login, 'identifier': identifier});
    return '${j['chat_id']}';
  }

  // ── groups ──

  @override
  Future<GroupTypes> groupTypes(String platform) async {
    final j = await _call('GET', '/groups/types', query: {'platform': platform});
    return GroupTypes.fromJson(j);
  }

  @override
  Future<PersonRef> resolvePerson(String platform, String login, String identifier) async {
    final j = await _call('POST', '/groups/resolve', body: {'platform': platform, 'login': login, 'identifier': identifier});
    return PersonRef.fromJson((j['contact'] as Map).cast());
  }

  @override
  Future<List<PersonRef>> contacts(String platform, String login) async {
    final j = await _call('GET', '/contacts', query: {'platform': platform, if (login.isNotEmpty) 'login': login});
    return [for (final c in (j['contacts'] as List? ?? const [])) if (c is Map) PersonRef.fromJson(c.cast())];
  }

  @override
  Future<List<PersonRef>> searchPeople(String platform, String login, String query) async {
    final j = await _call('POST', '/search', body: {'platform': platform, 'login': login, 'query': query});
    return [for (final c in (j['results'] as List? ?? const [])) if (c is Map) PersonRef.fromJson(c.cast())];
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes, String mime) async {
    final j = await _call('POST', '/uploads/avatar', bytes: bytes, headers: {'Content-Type': mime});
    return '${j['mxc'] ?? ''}';
  }

  @override
  Future<NewGroup> createGroup({
    required String platform,
    required String login,
    required String type,
    required String name,
    String topic = '',
    String username = '',
    String avatarMxc = '',
    List<String> participants = const [],
    int disappearMs = 0,
  }) async {
    final j = await _call('POST', '/groups', body: {
      'platform': platform,
      'login': login,
      'type': type,
      'name': name,
      if (topic.isNotEmpty) 'topic': topic,
      if (username.isNotEmpty) 'username': username,
      if (avatarMxc.isNotEmpty) 'avatar_mxc': avatarMxc,
      'participants': participants,
      if (disappearMs > 0) 'disappear_ms': disappearMs,
    });
    return NewGroup.fromJson(j);
  }

  @override
  Future<GroupDetails> group(String chatId) async => GroupDetails.fromJson(await _call('GET', '/chats/$chatId/group'));

  @override
  Future<GroupOutcome> editGroup(String chatId, {String? name, String? topic, String avatarMxc = ''}) async => GroupOutcome.fromJson(
      await _call('PATCH', '/chats/$chatId/group', body: {if (name != null) 'name': name, if (topic != null) 'topic': topic, if (avatarMxc.isNotEmpty) 'avatar_mxc': avatarMxc}));

  @override
  Future<GroupOutcome> addMember(String chatId, String user) async =>
      GroupOutcome.fromJson(await _call('POST', '/chats/$chatId/members', body: {'user': user}));

  @override
  Future<GroupOutcome> removeMember(String chatId, String user) async =>
      GroupOutcome.fromJson(await _call('DELETE', '/chats/$chatId/members/${Uri.encodeComponent(user)}'));

  @override
  Future<GroupOutcome> setRole(String chatId, String user, {required bool admin}) async => GroupOutcome.fromJson(
      await _call('PUT', '/chats/$chatId/members/${Uri.encodeComponent(user)}/role', body: {'role': admin ? 'admin' : 'member'}));

  @override
  Future<GroupOutcome> leaveGroup(String chatId) async => GroupOutcome.fromJson(await _call('POST', '/chats/$chatId/leave', body: const {}));

  // ── paying for credits through Bale ──

  @override
  Future<BalePayInfo> balePayInfo() async {
    try {
      return BalePayInfo.fromJson(await _call('GET', '/payments/bale'));
    } on GatewayException catch (e) {
      // No gateway, no payments on this server, or not signed in: nothing to offer.
      if (e.isUnavailable || e.isExpiredSession || e.code == 'payments_disabled') return BalePayInfo.off;
      rethrow;
    }
  }

  @override
  Future<BaleCheckout> balePayCheckout(String packId) async =>
      BaleCheckout.fromJson(await _call('POST', '/payments/bale/checkout', body: {'pack_id': packId}));

  @override
  Future<BalePayment> balePayStatus(String paymentId) async =>
      BalePayment.fromJson(await _call('GET', '/payments/bale/${Uri.encodeComponent(paymentId)}'));

  @override
  Future<String> mediaUrl(String relative) async {
    if (relative.isEmpty) return '';
    final token = await _ensureToken();
    return _uri('/$relative', {'token': token}).toString();
  }

  @override
  String? mediaUrlNow(String relative) {
    if (relative.isEmpty) return null;
    final token = _token;
    if (token == null || !_expires.isAfter(DateTime.now())) return null;
    return _uri('/$relative', {'token': token}).toString();
  }

  @override
  Stream<GatewayEvent> events() async* {
    if (kIsWeb) {
      // The browser's HTTP client buffers a response until it ends, so a
      // server-sent stream never arrives: the repository polls instead.
      throw UnsupportedError('event streams need a native client');
    }
    final req = http.Request('GET', _uri('/events'))
      ..headers['Accept'] = 'text/event-stream'
      ..headers['Authorization'] = 'Bearer ${await _ensureToken()}';
    final resp = await _http.send(req);
    if (resp.statusCode != 200) {
      final body = await resp.stream.bytesToString();
      Object? j;
      try {
        j = jsonDecode(body);
      } catch (_) {}
      final e = j is Map ? j['error'] : null;
      throw GatewayException(e is Map ? '${e['code']}' : 'error', e is Map ? '${e['message']}' : appL10n.theStreamWasRefused, status: resp.statusCode);
    }
    var name = '';
    final data = StringBuffer();
    await for (final line in resp.stream.transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.isEmpty) {
        if (data.isNotEmpty) {
          try {
            final j = jsonDecode(data.toString());
            if (j is Map) yield GatewayEvent.parse(name, j.cast());
          } catch (_) {
            // A frame that is not JSON is skipped; the stream goes on.
          }
        }
        name = '';
        data.clear();
      } else if (line.startsWith('event:')) {
        name = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        if (data.isNotEmpty) data.write('\n');
        data.write(line.substring(5).trimLeft());
      }
      // Lines starting with ':' are keep-alives.
    }
  }

  void close() => _http.close();
}
