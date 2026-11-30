/// The unified shapes the messenger gateway (`/_aseman/v1`) speaks, for every
/// network alike. What differs between networks is data in these (a chat's
/// [BridgedCaps], a platform's flows), never a different type.
library;

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
bool _bool(Object? v) => v == true;
String _str(Object? v) => v is String ? v : (v == null ? '' : '$v');
List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) => v is List
    ? [for (final e in v) if (e is Map) f(e.cast<String, dynamic>())]
    : <T>[];

/// Thrown for an error answer of the gateway. [source] is `bridge` when the
/// network's own bridge said it: its [code] then tells a person why (a wrong
/// phone number, a bad code).
class GatewayException implements Exception {
  const GatewayException(this.code, this.message, {this.status = 0, this.source = ''});
  final String code;
  final String message;
  final int status;
  final String source;

  bool get isExpiredSession => code == 'session_expired' || code == 'unauthenticated';
  bool get isUnavailable => status == 0 || status == 404 || status >= 502;

  @override
  String toString() => 'GatewayException($status, $code): $message';
}

// ── platforms and logins ─────────────────────────────────────────────────────

class LoginFlow {
  const LoginFlow({required this.id, required this.name, this.description = ''});
  final String id;
  final String name;
  final String description;
  factory LoginFlow.fromJson(Map<String, dynamic> j) =>
      LoginFlow(id: _str(j['id']), name: _str(j['name']), description: _str(j['description']));
}

class MessengerLogin {
  const MessengerLogin({
    required this.id,
    required this.name,
    required this.state,
    this.platform = '',
    this.phone = '',
    this.email = '',
    this.username = '',
  });
  final String id;
  final String name;

  /// CONNECTED, CONNECTING, TRANSIENT_DISCONNECT, BAD_CREDENTIALS, …
  final String state;
  final String platform;
  final String phone;
  final String email;
  final String username;

  bool get connected => state == 'CONNECTED';
  bool get needsAttention => state == 'BAD_CREDENTIALS' || state == 'UNKNOWN_ERROR' || state == 'LOGGED_OUT';

  /// What to call the account: its name, else whatever identifies it.
  String get label => [name, username, phone, email, id].firstWhere((s) => s.isNotEmpty);

  factory MessengerLogin.fromJson(Map<String, dynamic> j, {String platform = ''}) => MessengerLogin(
        id: _str(j['id']),
        name: _str(j['name']),
        state: _str(j['state']),
        platform: _str(j['platform']).isEmpty ? platform : _str(j['platform']),
        phone: _str(j['phone']),
        email: _str(j['email']),
        username: _str(j['username']),
      );
}

class StartChatInfo {
  const StartChatInfo({this.supported = false, this.kind = '', this.hint = '', this.example = ''});
  final bool supported;
  final String kind;
  final String hint;
  final String example;
  factory StartChatInfo.fromJson(Object? v) {
    final j = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    return StartChatInfo(
        supported: _bool(j['supported']), kind: _str(j['kind']), hint: _str(j['hint']), example: _str(j['example']));
  }
}

/// One network as the gateway lists it.
class MessengerPlatform {
  const MessengerPlatform({
    required this.id,
    required this.name,
    required this.state,
    required this.support,
    this.reason = '',
    this.requires = const [],
    this.startChat = const StartChatInfo(),
    this.webview = false,
    this.flows = const [],
    this.logins = const [],
    this.error = '',
  });
  final String id;
  final String name;

  /// up, down, error, disabled or unsupported.
  final String state;

  /// supported, experimental or unsupported.
  final String support;
  final String reason;
  final List<String> requires;
  final StartChatInfo startChat;
  final bool webview;
  final List<LoginFlow> flows;
  final List<MessengerLogin> logins;
  final String error;

  bool get isUp => state == 'up';
  bool get canLogin => isUp && flows.isNotEmpty;

  factory MessengerPlatform.fromJson(Map<String, dynamic> j) {
    final id = _str(j['id']);
    return MessengerPlatform(
      id: id,
      name: _str(j['name']),
      state: _str(j['state']),
      support: _str(j['support']),
      reason: _str(j['reason']),
      requires: [for (final r in (j['requires'] as List? ?? const [])) '$r'],
      startChat: StartChatInfo.fromJson(j['start_chat']),
      webview: _bool(j['webview']),
      flows: _list(j['flows'], LoginFlow.fromJson),
      logins: _list(j['logins'], (m) => MessengerLogin.fromJson(m, platform: id)),
      error: _str(j['error']),
    );
  }
}

// ── login steps ──────────────────────────────────────────────────────────────

class LoginOption {
  const LoginOption(this.id, this.name);
  final String id;
  final String name;
}

class LoginField {
  const LoginField({
    required this.id,
    required this.type,
    required this.name,
    this.description = '',
    this.defaultValue = '',
    this.placeholder = '',
    this.optional = false,
    this.pattern = '',
    this.options = const [],
  });
  final String id;

  /// username, phone_number, email, password, 2fa_code, token, url, domain, select.
  final String type;
  final String name;
  final String description;
  final String defaultValue;
  final String placeholder;
  final bool optional;
  final String pattern;
  final List<LoginOption> options;

  bool get secret => type == 'password' || type == 'token';

  factory LoginField.fromJson(Map<String, dynamic> j) => LoginField(
        id: _str(j['id']),
        type: _str(j['type']),
        name: _str(j['name']),
        description: _str(j['description']),
        defaultValue: _str(j['default']),
        placeholder: _str(j['placeholder']),
        optional: _bool(j['optional']),
        pattern: _str(j['pattern']),
        options: _list(j['options'], (o) => LoginOption(_str(o['id']), _str(o['name']))),
      );
}

class LoginDisplay {
  const LoginDisplay({required this.kind, this.data = '', this.imageUrl = ''});

  /// qr, emoji, code or nothing.
  final String kind;
  final String data;
  final String imageUrl;
  factory LoginDisplay.fromJson(Map<String, dynamic> j) =>
      LoginDisplay(kind: _str(j['kind']), data: _str(j['data']), imageUrl: _str(j['image_url']));
}

/// One way a value of a cookie step can be had (a cookie, a header, ...).
class CookieSource {
  const CookieSource({required this.type, required this.name, this.cookieDomain = '', this.requestUrlRegex = ''});
  final String type;
  final String name;
  final String cookieDomain;
  final String requestUrlRegex;
  factory CookieSource.fromJson(Map<String, dynamic> j) => CookieSource(
        type: _str(j['type']),
        name: _str(j['name']),
        cookieDomain: _str(j['cookie_domain']),
        requestUrlRegex: _str(j['request_url_regex']),
      );
}

/// One value the bridge needs from the page, submitted under [id].
class CookieField {
  const CookieField({required this.id, this.required = false, this.sources = const [], this.pattern = ''});
  final String id;
  final bool required;
  final List<CookieSource> sources;
  final String pattern;
  factory CookieField.fromJson(Map<String, dynamic> j) => CookieField(
        id: _str(j['id']),
        required: _bool(j['required']),
        sources: _list(j['sources'], CookieSource.fromJson),
        pattern: _str(j['pattern']),
      );
}

/// A step that has the person sign in on a web page and hand back what it stored.
class LoginCookies {
  const LoginCookies({
    required this.url,
    this.fields = const [],
    this.userAgent = '',
    this.waitForUrlPattern = '',
    this.extractJs = '',
    this.hidden = false,
    this.jsRequired = false,
  });
  final String url;
  final String userAgent;
  final String waitForUrlPattern;
  final String extractJs;
  final bool hidden;

  /// The bridge says the page's script must run to get a value: pasting cannot do that.
  final bool jsRequired;
  final List<CookieField> fields;
  factory LoginCookies.fromJson(Map<String, dynamic> j) => LoginCookies(
        url: _str(j['url']),
        userAgent: _str(j['user_agent']),
        waitForUrlPattern: _str(j['wait_for_url_pattern']),
        extractJs: _str(j['extract_js']),
        hidden: _bool(j['hidden']),
        jsRequired: _bool(j['js_required']),
        fields: _list(j['fields'], CookieField.fromJson),
      );
}

/// One step of a login. The bridge drives it: the app only draws what the
/// step asks for and sends back what it asked, so a bridge that changes its
/// login does not need a new client.
class LoginStep {
  const LoginStep({
    required this.processId,
    required this.stepId,
    required this.type,
    this.platform = '',
    this.instructions = '',
    this.canCancel = false,
    this.fields = const [],
    this.display,
    this.cookies,
    this.loginId = '',
  });
  final String processId;
  final String stepId;

  /// user_input, display_and_wait, cookies, client_http, webauthn or complete.
  final String type;
  final String platform;
  final String instructions;
  final bool canCancel;
  final List<LoginField> fields;
  final LoginDisplay? display;
  final LoginCookies? cookies;
  final String loginId;

  bool get done => type == 'complete';

  factory LoginStep.fromJson(Map<String, dynamic> j, {String platform = ''}) => LoginStep(
        processId: _str(j['process_id']),
        stepId: _str(j['step_id']),
        type: _str(j['type']),
        platform: platform,
        instructions: _str(j['instructions']),
        canCancel: _bool(j['can_cancel']),
        fields: _list(j['fields'], LoginField.fromJson),
        display: j['display'] is Map ? LoginDisplay.fromJson((j['display'] as Map).cast()) : null,
        cookies: j['cookies'] is Map ? LoginCookies.fromJson((j['cookies'] as Map).cast()) : null,
        loginId: _str(j['login_id']),
      );
}

// ── chats and messages ───────────────────────────────────────────────────────

/// What a chat accepts, as its bridge reports it.
class BridgedCaps {
  const BridgedCaps({
    this.reply = false,
    this.edit = false,
    this.delete = false,
    this.reaction = false,
    this.thread = false,
    this.files = false,
    this.maxText = 0,
    this.maxFileBytes = 0,
    this.readReceipts = false,
    this.typing = false,
  });
  final bool reply, edit, delete, reaction, thread, files, readReceipts, typing;
  final int maxText;
  final int maxFileBytes;
  factory BridgedCaps.fromJson(Object? v) {
    final j = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    return BridgedCaps(
      reply: _bool(j['reply']),
      edit: _bool(j['edit']),
      delete: _bool(j['delete']),
      reaction: _bool(j['reaction']),
      thread: _bool(j['thread']),
      files: _bool(j['files']),
      maxText: _int(j['max_text']),
      maxFileBytes: _int(j['max_file_bytes']),
      readReceipts: _bool(j['read_receipts']),
      typing: _bool(j['typing']),
    );
  }
}

class BridgedSender {
  const BridgedSender({required this.id, required this.name, this.avatar = '', this.me = false});
  final String id;
  final String name;
  final String avatar;
  final bool me;
  factory BridgedSender.fromJson(Object? v) {
    final j = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    return BridgedSender(id: _str(j['id']), name: _str(j['name']), avatar: _str(j['avatar']), me: _bool(j['me']));
  }
}

class BridgedMedia {
  const BridgedMedia({required this.url, this.mime = '', this.name = '', this.size = 0, this.width = 0, this.height = 0, this.durationMs = 0, this.voice = false});
  final String url;
  final String mime;
  final String name;
  final int size;
  final int width;
  final int height;
  final int durationMs;
  final bool voice;
  factory BridgedMedia.fromJson(Map<String, dynamic> j) => BridgedMedia(
        url: _str(j['url']),
        mime: _str(j['mime']),
        name: _str(j['name']),
        size: _int(j['size']),
        width: _int(j['width']),
        height: _int(j['height']),
        durationMs: _int(j['duration_ms']),
        voice: _bool(j['voice']),
      );
}

class BridgedReaction {
  const BridgedReaction({required this.key, required this.count, this.mine = false});
  final String key;
  final int count;
  final bool mine;
}

class BridgedMessage {
  const BridgedMessage({
    required this.id,
    required this.chatId,
    required this.sender,
    required this.kind,
    required this.body,
    required this.ts,
    this.media,
    this.replyTo = '',
    this.thread = '',
    this.edited = false,
    this.redacted = false,
    this.reactions = const [],
    this.location = '',
  });
  final String id;
  final String chatId;
  final BridgedSender sender;

  /// text, notice, emote, image, video, audio, file, sticker or location.
  final String kind;
  final String body;
  final int ts;
  final BridgedMedia? media;
  final String replyTo;
  final String thread;
  final bool edited;
  final bool redacted;
  final List<BridgedReaction> reactions;
  final String location;

  DateTime get at => DateTime.fromMillisecondsSinceEpoch(ts);

  factory BridgedMessage.fromJson(Map<String, dynamic> j) => BridgedMessage(
        id: _str(j['id']),
        chatId: _str(j['chat_id']),
        sender: BridgedSender.fromJson(j['sender']),
        kind: _str(j['kind']).isEmpty ? 'text' : _str(j['kind']),
        body: _str(j['body']),
        ts: _int(j['ts']),
        media: j['media'] is Map ? BridgedMedia.fromJson((j['media'] as Map).cast()) : null,
        replyTo: _str(j['reply_to']),
        thread: _str(j['thread']),
        edited: _bool(j['edited']),
        redacted: _bool(j['redacted']),
        reactions: _list(j['reactions'], (r) => BridgedReaction(key: _str(r['key']), count: _int(r['count']), mine: _bool(r['mine']))),
        location: _str(j['location']),
      );
}

class BridgedChat {
  const BridgedChat({
    required this.id,
    required this.platform,
    required this.title,
    required this.kind,
    this.loginId = '',
    this.avatar = '',
    this.workspace = '',
    this.members = 0,
    this.unread = 0,
    this.last,
    this.activityAt = 0,
    this.request = false,
    this.blocked = false,
    this.caps = const BridgedCaps(),
    this.agentAccess = false,
  });
  final String id;
  final String platform;
  final String loginId;
  final String title;

  /// dm, group or channel.
  final String kind;
  final String avatar;
  final String workspace;
  final int members;
  final int unread;
  final BridgedMessage? last;
  final int activityAt;
  final bool request;
  final bool blocked;
  final BridgedCaps caps;

  /// Whether the person let their agents read this chat. Off until they do.
  final bool agentAccess;

  factory BridgedChat.fromJson(Map<String, dynamic> j) => BridgedChat(
        id: _str(j['id']),
        platform: _str(j['platform']),
        loginId: _str(j['login_id']),
        title: _str(j['title']).isEmpty ? 'Chat' : _str(j['title']),
        kind: _str(j['kind']),
        avatar: _str(j['avatar']),
        workspace: _str(j['workspace']),
        members: _int(j['members']),
        unread: _int(j['unread']),
        last: j['last'] is Map ? BridgedMessage.fromJson((j['last'] as Map).cast()) : null,
        activityAt: _int(j['activity_at']),
        request: _bool(j['request']),
        blocked: _bool(j['blocked']),
        caps: BridgedCaps.fromJson(j['caps']),
        agentAccess: _bool(j['agent_access']),
      );
}

/// One change the gateway streams.
class GatewayEvent {
  const GatewayEvent(this.type, {this.chatId = '', this.chat, this.message, this.typing = const [], this.snapshot});
  final String type;
  final String chatId;
  final BridgedChat? chat;
  final BridgedMessage? message;
  final List<String> typing;

  /// The opening `snapshot` event: every chat as it is now.
  final List<BridgedChat>? snapshot;

  factory GatewayEvent.parse(String type, Map<String, dynamic> j) {
    if (type == 'snapshot') {
      return GatewayEvent(type, snapshot: _list(j['chats'], BridgedChat.fromJson));
    }
    return GatewayEvent(
      _str(j['type']).isEmpty ? type : _str(j['type']),
      chatId: _str(j['chat_id']),
      chat: j['chat'] is Map ? BridgedChat.fromJson((j['chat'] as Map).cast()) : null,
      message: j['message'] is Map ? BridgedMessage.fromJson((j['message'] as Map).cast()) : null,
      typing: [for (final t in (j['typing'] as List? ?? const [])) '$t'],
    );
  }
}
