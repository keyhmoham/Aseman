/// The unified shapes the messenger gateway (`/_buddy/v1`) speaks, for every
/// network alike. What differs between networks is data in these (a chat's
/// [BridgedCaps], a platform's flows), never a different type.
library;

import '../../core/l10n/l10n.dart';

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
  String toString() => appL10n.gatewayexception(status, code, message);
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
    this.groups = const GroupSupport(),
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

  /// What a person can change about a group of this network (what its bridge takes).
  final GroupSupport groups;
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
      groups: GroupSupport.fromJson(j['groups']),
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
    this.editMaxAgeSeconds = 0,
    this.editMaxCount = 0,
    this.deleteMaxAgeSeconds = 0,
    this.deleteForMe = false,
    this.location = false,
    this.poll = false,
    this.pollEnd = false,
    this.pollHiddenVotes = false,
    this.pollMaxOptions = 0,
    this.pollMultipleOnly = false,
    this.pollOptionMaxLength = 0,
    this.reactionLimit = 0,
    this.allowedReactions = const [],
    this.customEmoji = false,
    this.disappearingMs = const [],
    this.formatting = const [],
    this.image = false,
    this.video = false,
    this.audio = false,
    this.voice = false,
    this.gif = false,
    this.sticker = false,
    this.caption = false,
  });
  final bool reply, edit, delete, reaction, thread, files, readReceipts, typing;
  final int maxText;
  final int maxFileBytes;

  /// What the room's bridge declares (com.beeper.room_features); nothing declared is off.
  final int editMaxAgeSeconds, editMaxCount, deleteMaxAgeSeconds;
  final bool deleteForMe, location, poll, pollEnd, pollHiddenVotes, pollMultipleOnly, customEmoji;
  final int pollMaxOptions, pollOptionMaxLength;

  /// How many reactions one person may leave on a message (0: not said), and which emoji are allowed (empty: any).
  final int reactionLimit;
  final List<String> allowedReactions;
  final List<int> disappearingMs;
  final List<String> formatting;
  final bool image, video, audio, voice, gif, sticker, caption;

  bool formats(String feature) => formatting.contains(feature);

  factory BridgedCaps.fromJson(Object? v) {
    final j = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    List<T> list<T>(Object? x, T Function(Object?) f) => x is List ? [for (final e in x) f(e)] : <T>[];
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
      editMaxAgeSeconds: _int(j['edit_max_age_s']),
      editMaxCount: _int(j['edit_max_count']),
      deleteMaxAgeSeconds: _int(j['delete_max_age_s']),
      deleteForMe: _bool(j['delete_for_me']),
      location: _bool(j['location']),
      poll: _bool(j['poll']),
      pollEnd: _bool(j['poll_end']),
      pollHiddenVotes: _bool(j['poll_hidden_votes']),
      pollMaxOptions: _int(j['poll_max_options']),
      pollMultipleOnly: _bool(j['poll_multiple_choice_only']),
      pollOptionMaxLength: _int(j['poll_option_max_length']),
      reactionLimit: _int(j['reaction_limit']),
      allowedReactions: list(j['allowed_reactions'], _str),
      customEmoji: _bool(j['custom_emoji']),
      disappearingMs: list(j['disappearing_ms'], _int),
      formatting: list(j['formatting'], _str),
      image: _bool(j['image']),
      video: _bool(j['video']),
      audio: _bool(j['audio']),
      voice: _bool(j['voice']),
      gif: _bool(j['gif']),
      sticker: _bool(j['sticker']),
      caption: _bool(j['caption']),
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
  const BridgedReaction({required this.key, required this.count, this.mine = false, this.by = const []});
  final String key;
  final int count;
  final bool mine;

  /// Who reacted, by name (at most 20).
  final List<String> by;
}

class PollAnswer {
  const PollAnswer({required this.id, required this.text, this.votes = 0, this.mine = false});
  final String id;
  final String text;
  final int votes;
  final bool mine;
}

/// A poll message, its votes counted by the gateway.
class BridgedPoll {
  const BridgedPoll({required this.question, required this.answers, this.maxSelections = 1, this.disclosed = true, this.ended = false, this.voters = 0});
  final String question;
  final List<PollAnswer> answers;
  final int maxSelections;
  final bool disclosed;
  final bool ended;
  final int voters;

  factory BridgedPoll.fromJson(Map<String, dynamic> j) => BridgedPoll(
        question: _str(j['question']),
        answers: _list(j['answers'], (a) => PollAnswer(id: _str(a['id']), text: _str(a['text']), votes: _int(a['votes']), mine: _bool(a['mine']))),
        maxSelections: _int(j['max_selections']) <= 0 ? 1 : _int(j['max_selections']),
        disclosed: j['disclosed'] != false,
        ended: _bool(j['ended']),
        voters: _int(j['voters']),
      );

  Map<String, dynamic> toJson() => {
        'question': question,
        'max_selections': maxSelections,
        'disclosed': disclosed,
        'ended': ended,
        'voters': voters,
        'answers': [for (final a in answers) {'id': a.id, 'text': a.text, 'votes': a.votes, 'mine': a.mine}],
      };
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
    this.html = '',
    this.poll,
    this.native = const {},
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

  /// The formatted body (HTML). Parse it against a short allow-list; never render it as HTML.
  final String html;
  final BridgedPoll? poll;

  /// What the network's bridge added (fi.mau.*, com.beeper.*, org.matrix.msc*): the data a plugin draws from.
  final Map<String, dynamic> native;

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
        reactions: _list(j['reactions'], (r) => BridgedReaction(key: _str(r['key']), count: _int(r['count']), mine: _bool(r['mine']), by: [for (final n in (r['by'] as List? ?? const [])) '$n'])),
        location: _str(j['location']),
        html: _str(j['html']),
        poll: j['poll'] is Map ? BridgedPoll.fromJson((j['poll'] as Map).cast()) : null,
        native: j['native'] is Map ? (j['native'] as Map).cast<String, dynamic>() : const {},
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
        title: _str(j['title']).isEmpty ? appL10n.chat : _str(j['title']),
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
  const GatewayEvent(this.type,
      {this.chatId = '', this.chat, this.message, this.typing = const [], this.snapshot, this.platform = '', this.state = '', this.count = 0});
  final String type;

  /// A `sync` event: which network's chat list it is about, whether it is `syncing` or `idle`,
  /// and how many chats the network has.
  final String platform;
  final String state;
  final int count;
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
      platform: _str(j['platform']),
      state: _str(j['state']),
      count: j['count'] is num ? (j['count'] as num).toInt() : 0,
    );
  }
}

/// Where a network's chat list stands: how many chats the person has there and whether more are
/// still arriving (a bridge makes one room per chat after a login, over seconds or minutes).
class PlatformSync {
  const PlatformSync({required this.platform, this.chats = 0, this.syncing = false, this.joined = 0});
  final String platform;
  final int chats;
  final bool syncing;

  /// Rooms the gateway joined on this call that the live stream had missed.
  final int joined;

  factory PlatformSync.fromJson(Map<String, dynamic> j) => PlatformSync(
        platform: _str(j['platform']),
        chats: j['chats'] is num ? (j['chats'] as num).toInt() : 0,
        syncing: j['syncing'] == true,
        joined: j['joined'] is num ? (j['joined'] as num).toInt() : 0,
      );
}


/// A messenger plugin the gateway offers: what it is, which networks it draws, and the hash of its code.
class PluginInfo {
  const PluginInfo({
    required this.id,
    required this.name,
    required this.version,
    required this.hash,
    this.networks = const [],
    this.hooks = const [],
    this.capabilities = const [],
    this.size = 0,
  });
  final String id;
  final String name;
  final String version;
  final String hash;
  final List<String> networks;
  final List<String> hooks;
  final List<String> capabilities;
  final int size;

  /// Whether it draws messages of [network] ("*" is every network).
  bool drawsFor(String network) => networks.contains('*') || networks.contains(network);

  factory PluginInfo.fromJson(Map<String, dynamic> j) => PluginInfo(
        id: _str(j['id']),
        name: _str(j['name']),
        version: _str(j['version']),
        hash: _str(j['hash']),
        networks: [for (final n in (j['networks'] as List? ?? const [])) '$n'],
        hooks: [for (final n in (j['hooks'] as List? ?? const [])) '$n'],
        capabilities: [for (final n in (j['capabilities'] as List? ?? const [])) '$n'],
        size: _int(j['size']),
      );
}


// ── groups ───────────────────────────────────────────────────────────────────

/// Which changes to a group a network's bridge takes from this app.
class GroupSupport {
  const GroupSupport({this.rename = false, this.topic = false, this.avatar = false, this.invite = false, this.kick = false, this.leave = false, this.roles = false});
  final bool rename, topic, avatar, invite, kick, leave, roles;

  bool get any => rename || topic || avatar || invite || kick || leave || roles;

  factory GroupSupport.fromJson(Object? v) {
    final j = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    return GroupSupport(
      rename: _bool(j['rename']),
      topic: _bool(j['topic']),
      avatar: _bool(j['avatar']),
      invite: _bool(j['invite']),
      kick: _bool(j['kick']),
      leave: _bool(j['leave']),
      roles: _bool(j['roles']),
    );
  }
}

/// How a bridge limits one field of a new group.
class GroupFieldRule {
  const GroupFieldRule({this.allowed = false, this.required = false, this.minLength = 0, this.maxLength = 0, this.timers = const []});
  final bool allowed;
  final bool required;
  final int minLength;
  final int maxLength;

  /// For disappearing messages: the timers the network allows, in milliseconds.
  final List<int> timers;

  factory GroupFieldRule.fromJson(Object? v) {
    final j = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    final settings = j['settings'] is Map ? (j['settings'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    return GroupFieldRule(
      allowed: _bool(j['allowed']),
      required: _bool(j['required']),
      minLength: _int(j['min_length']),
      maxLength: _int(j['max_length']),
      timers: [for (final t in (settings['timers'] as List? ?? const [])) _int(t)],
    );
  }
}

/// One kind of group a network can create ("group", "public-channel"...), with the bridge's limits.
class GroupType {
  const GroupType({
    required this.id,
    this.description = '',
    this.name = const GroupFieldRule(),
    this.username = const GroupFieldRule(),
    this.avatar = const GroupFieldRule(),
    this.topic = const GroupFieldRule(),
    this.disappear = const GroupFieldRule(),
    this.participants = const GroupFieldRule(),
  });
  final String id;
  final String description;
  final GroupFieldRule name, username, avatar, topic, disappear, participants;

  factory GroupType.fromJson(Map<String, dynamic> j) => GroupType(
        id: _str(j['id']),
        description: _str(j['description']),
        name: GroupFieldRule.fromJson(j['name']),
        username: GroupFieldRule.fromJson(j['username']),
        avatar: GroupFieldRule.fromJson(j['avatar']),
        topic: GroupFieldRule.fromJson(j['topic']),
        disappear: GroupFieldRule.fromJson(j['disappear']),
        participants: GroupFieldRule.fromJson(j['participants']),
      );
}

/// What groups a network can create, and what it lets be changed afterwards.
class GroupTypes {
  const GroupTypes({this.types = const [], this.manage = const GroupSupport()});
  final List<GroupType> types;
  final GroupSupport manage;
  bool get canCreate => types.isNotEmpty;

  factory GroupTypes.fromJson(Map<String, dynamic> j) =>
      GroupTypes(types: _list(j['types'], GroupType.fromJson), manage: GroupSupport.fromJson(j['manage']));
}

/// A person of a network: someone to add to a group.
class PersonRef {
  const PersonRef({required this.id, this.name = '', this.avatar = '', this.mxid = '', this.identifiers = const []});
  final String id;
  final String name;
  final String avatar;

  /// The person's Matrix user (what the gateway invites to an existing group).
  final String mxid;
  final List<String> identifiers;

  String get label => name.isNotEmpty ? name : (identifiers.isNotEmpty ? identifiers.first : id);

  factory PersonRef.fromJson(Map<String, dynamic> j) => PersonRef(
        id: _str(j['id']),
        name: _str(j['name']),
        avatar: _str(j['avatar']),
        mxid: _str(j['mxid']),
        identifiers: [for (final i in (j['identifiers'] as List? ?? const [])) '$i'],
      );
}

/// One member of a group.
class GroupMember {
  const GroupMember({required this.id, required this.name, this.avatar = '', this.me = false, this.admin = false, this.pending = false, this.canRemove = false, this.canSetRole = false});
  final String id;
  final String name;
  final String avatar;
  final bool me;
  final bool admin;

  /// Invited, not joined yet.
  final bool pending;
  final bool canRemove;
  final bool canSetRole;

  factory GroupMember.fromJson(Map<String, dynamic> j) => GroupMember(
        id: _str(j['id']),
        name: _str(j['name']),
        avatar: _str(j['avatar']),
        me: _bool(j['me']),
        admin: _str(j['role']) == 'admin',
        pending: _bool(j['pending']),
        canRemove: _bool(j['can_remove']),
        canSetRole: _bool(j['can_set_role']),
      );
}

/// What the person may do to a group right now: their power in the room, narrowed by what the
/// network's bridge takes.
class GroupCan {
  const GroupCan({this.rename = false, this.topic = false, this.avatar = false, this.invite = false, this.kick = false, this.roles = false, this.leave = false});
  final bool rename, topic, avatar, invite, kick, roles, leave;

  bool get edit => rename || topic || avatar;

  factory GroupCan.fromJson(Object? v) {
    final j = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
    return GroupCan(
      rename: _bool(j['rename']),
      topic: _bool(j['topic']),
      avatar: _bool(j['avatar']),
      invite: _bool(j['invite']),
      kick: _bool(j['kick']),
      roles: _bool(j['roles']),
      leave: _bool(j['leave']),
    );
  }
}

/// A group's page: details, members and what the person may do.
class GroupDetails {
  const GroupDetails({required this.chatId, required this.name, this.topic = '', this.avatar = '', this.members = const [], this.can = const GroupCan()});
  final String chatId;
  final String name;
  final String topic;
  final String avatar;
  final List<GroupMember> members;
  final GroupCan can;

  factory GroupDetails.fromJson(Map<String, dynamic> j) {
    final g = j['group'] is Map ? (j['group'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    return GroupDetails(
      chatId: _str(g['chat_id']),
      name: _str(g['name']),
      topic: _str(g['topic']),
      avatar: _str(g['avatar']),
      members: _list(g['members'], GroupMember.fromJson),
      can: GroupCan.fromJson(j['can']),
    );
  }
}

/// What became of a change after the network's bridge handled it. [pending]: it was sent and
/// the network had not said yet.
class GroupOutcome {
  const GroupOutcome({this.ok = false, this.pending = false, this.unconfirmed = false});
  final bool ok;
  final bool pending;

  /// Done on this server; the network's own answer cannot be seen (leaving a group).
  final bool unconfirmed;
  factory GroupOutcome.fromJson(Map<String, dynamic> j) => GroupOutcome(ok: _bool(j['ok']), pending: _bool(j['pending']), unconfirmed: _bool(j['unconfirmed']));
}

/// A group that was created. [failed] says who the network would not add, with why.
class NewGroup {
  const NewGroup({required this.chatId, this.pending = false, this.failed = const {}});
  final String chatId;
  final bool pending;
  final Map<String, String> failed;

  factory NewGroup.fromJson(Map<String, dynamic> j) {
    final f = j['failed'] is Map ? (j['failed'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    return NewGroup(
      chatId: _str(j['chat_id']),
      pending: _bool(j['pending']),
      failed: {for (final e in f.entries) e.key: e.value is Map ? _str((e.value as Map)['reason']) : _str(e.value)},
    );
  }
}
