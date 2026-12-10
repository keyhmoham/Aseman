/// A workspace (space) as returned by the Buddy spaces namespace.
import 'dart:convert';

import '../../core/l10n/l10n.dart';
import 'agent_humanoid.dart';
import 'uploaded_file.dart';

class Workspace {
  const Workspace({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description = '',
    this.public = false,
    this.home = false,
    this.role = '',
    this.avatar = '',
    this.spaceKind = '',
    this.working = false,
    this.seenAt,
    this.lastRoomId = '',
    this.lastBody = '',
    this.lastSenderId = '',
    this.lastSenderName = '',
    this.lastAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String description;
  final bool public;
  final bool home;

  /// Caller's role in this space ("owner", "admin", "member", "guest") as
  /// returned by `spaces.space_list`. Empty when unknown.
  final String role;

  bool get isOwner => role == 'owner';

  /// Its owner and admins may change it (its name, its avatar, ...).
  bool get canManage => role == 'owner' || role == 'admin';

  /// The workspace's picture: a stored file's id, "" when it has none.
  final String avatar;

  /// Expo `space_kind`: `workspace` | `room` | `direct` (directs omitted from list).
  final String spaceKind;

  /// From `activity.working` on `spaces.space_list`.
  final bool working;

  /// How far the caller has read this project (`seen_at`).
  final DateTime? seenAt;

  /// Latest conversation activity from `activity.last_message` (Home Rooms row).
  final String lastRoomId;
  final String lastBody;
  final String lastSenderId;
  final String lastSenderName;
  final DateTime? lastAt;

  factory Workspace.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] is Map
        ? (json['profile'] as Map).cast<String, dynamic>()
        : const {};
    final activity = json['activity'] is Map
        ? (json['activity'] as Map).cast<String, dynamic>()
        : const {};
    final last = activity['last_message'] is Map
        ? (activity['last_message'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final sender = last['sender'] is Map
        ? (last['sender'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final senderName = '${sender['display_name'] ?? ''}'.trim().isNotEmpty
        ? '${sender['display_name']}'.trim()
        : '${sender['handle'] ?? ''}'.trim();
    return Workspace(
      id: json['id'] as String? ?? '',
      ownerId: json['owner_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      public: json['public'] as bool? ?? false,
      home: json['home'] as bool? ?? false,
      role: json['role'] as String? ?? '',
      avatar: '${json['avatar'] ?? profile['avatar'] ?? ''}',
      spaceKind: '${json['space_kind'] ?? ''}',
      working: activity['working'] == true,
      seenAt: DateTime.tryParse('${json['seen_at'] ?? ''}')?.toLocal(),
      lastRoomId: '${last['room_id'] ?? ''}',
      lastBody: '${last['body'] ?? ''}',
      lastSenderId: '${sender['id'] ?? ''}',
      lastSenderName: senderName,
      lastAt: DateTime.tryParse('${last['created_at'] ?? ''}')?.toLocal(),
    );
  }

  /// The same workspace with another avatar.
  Workspace withAvatar(String avatar) => Workspace(
    id: id,
    ownerId: ownerId,
    name: name,
    description: description,
    public: public,
    home: home,
    role: role,
    avatar: avatar,
    spaceKind: spaceKind,
    working: working,
    seenAt: seenAt,
    lastRoomId: lastRoomId,
    lastBody: lastBody,
    lastSenderId: lastSenderId,
    lastSenderName: lastSenderName,
    lastAt: lastAt,
  );

  String get initials {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'W';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

/// A room inside a workspace.
class WorkspaceRoom {
  const WorkspaceRoom({
    required this.id,
    required this.spaceId,
    required this.name,
    this.topic = '',
    this.purpose = '',
    this.icon = '',
    this.color = '',
  });

  final String id;
  final String spaceId;
  final String name;
  final String topic;

  /// What the room is for, and the icon and colour (#rrggbb) it wears.
  final String purpose;
  final String icon;
  final String color;

  factory WorkspaceRoom.fromJson(Map<String, dynamic> json) => WorkspaceRoom(
    id: json['id'] as String? ?? '',
    spaceId: json['space_id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    topic: json['topic'] as String? ?? '',
    purpose: json['purpose'] as String? ?? '',
    icon: json['icon'] as String? ?? '',
    color: json['color'] as String? ?? '',
  );
}

/// A conversation thread of a room (`spaces.thread_list`): its own message
/// history and its own context for the room's agents. The room itself is its
/// main thread ([isMain]); threads are addressed like rooms by their [id].
class RoomThread {
  const RoomThread({
    required this.id,
    required this.title,
    this.roomId = '',
    this.isMain = false,
    this.updatedAt,
    this.lastBody = '',
    this.lastAt,
  });

  final String id;
  final String title;

  /// The room the thread belongs to.
  final String roomId;
  final bool isMain;
  final DateTime? updatedAt;

  /// The newest message, for the thread list.
  final String lastBody;
  final DateTime? lastAt;

  /// When something last happened in it.
  DateTime? get activeAt => lastAt ?? updatedAt;

  factory RoomThread.fromJson(
    Map<String, dynamic> json, {
    bool isMain = false,
  }) {
    final last = json['last'] is Map
        ? (json['last'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    return RoomThread(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? (isMain ? 'Main' : 'Thread'),
      roomId: json['room_id'] as String? ?? '',
      isMain: isMain,
      updatedAt: DateTime.tryParse('${json['updated_at'] ?? ''}')?.toLocal(),
      lastBody: last['body'] as String? ?? '',
      lastAt: DateTime.tryParse('${last['created_at'] ?? ''}')?.toLocal(),
    );
  }
}

/// A room message as returned by spaces.message_list.
/// One emoji reaction on a message (users.dm_react / reactions JSON).
class MessageReaction {
  const MessageReaction({required this.userId, required this.emoji});
  final String userId;
  final String emoji;
}

class RoomMessage {
  const RoomMessage({
    required this.id,
    required this.spaceId,
    required this.roomId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.kind = 'message',
    this.mentions = const [],
    this.attachments = const [],
    this.senderName = '',
    this.senderIsAgent = false,
    this.agentId = '',
    this.senderAvatar = '',
    this.replyTo = '',
    this.editedAt,
    this.reactions = const [],
    this.directId = '',
  });

  final String id;
  final String spaceId;
  final String roomId;
  final String senderId;
  final String body;
  final DateTime createdAt;

  /// "message" (normal conversation) or "log" (agentic-flow content rendered as
  /// a collapsible section, e.g. buddy's plans/dispatches/tool outputs).
  final String kind;

  /// Explicitly mentioned member ids (users and agents) attached to the
  /// message; mentioned agents are triggered to respond.
  final List<String> mentions;

  /// Files attached to this message (photos, gifs, audio, voice, video,
  /// documents). Each entry carries its own metadata + streaming content url.
  final List<UploadedFile> attachments;

  /// The sender's display name and whether it is a bot, as the node resolved
  /// them when listing the room (empty when it did not).
  final String senderName;
  final bool senderIsAgent;

  /// Set when an agent (the personal assistant) wrote this message even
  /// though it is stored under the user's own account (saved-messages chat).
  final String agentId;

  /// The sender's picture (a stored file's id), "" when it has none.
  final String senderAvatar;

  /// The message of the room this one answers (empty when none).
  final String replyTo;

  /// When its sender last changed it (null when never).
  final DateTime? editedAt;

  /// Emoji reactions when the payload carries them (users.dm_list).
  final List<MessageReaction> reactions;

  /// users.directs row id when known (distinct from the spaces room message
  /// id). dm_react / dm_hide / dm_keep need this; empty for space-only rows.
  final String directId;

  bool get edited => editedAt != null;

  /// Id to use with users.dm_* actions when available.
  String get usersDirectId => directId.isNotEmpty ? directId : '';

  /// Message pages can rotate at the same length or enrich an existing
  /// attachment. Compare visible content rather than only the oldest ID.
  bool hasSameContentAs(RoomMessage other) =>
      id == other.id &&
      senderId == other.senderId &&
      body == other.body &&
      kind == other.kind &&
      createdAt == other.createdAt &&
      replyTo == other.replyTo &&
      editedAt == other.editedAt &&
      directId == other.directId &&
      _sameList(mentions, other.mentions, (a, b) => a == b) &&
      _sameList(
        reactions,
        other.reactions,
        (a, b) => a.userId == b.userId && a.emoji == b.emoji,
      ) &&
      _sameList(
        attachments,
        other.attachments,
        (a, b) =>
            a.id == b.id &&
            a.name == b.name &&
            a.mime == b.mime &&
            a.size == b.size &&
            a.contentUrl == b.contentUrl,
      );

  static bool _sameList<T>(
    List<T> left,
    List<T> right,
    bool Function(T, T) equal,
  ) {
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (!equal(left[i], right[i])) return false;
    }
    return true;
  }

  factory RoomMessage.fromJson(Map<String, dynamic> json) => RoomMessage(
    id: json['id'] as String? ?? '',
    spaceId: json['space_id'] as String? ?? '',
    roomId: json['room_id'] as String? ?? '',
    // Expo DirectMessage uses from_id; room messages use sender_id / sender.
    senderId: json['sender_id'] as String? ?? json['from_id'] as String? ?? '',
    body: json['deleted'] == true ? '' : (json['body'] as String? ?? ''),
    kind: json['kind'] as String? ?? 'message',
    createdAt:
        DateTime.tryParse(
          json['created_at'] as String? ?? json['sent_at'] as String? ?? '',
        ) ??
        DateTime.now(),
    mentions: _strings(json['mentions']),
    attachments: _attachments(json['attachments']),
    senderName: _senderName(json['sender']),
    senderIsAgent:
        (json['sender'] is Map && json['sender']['kind'] == 'bot') ||
        '${json['agent_id'] ?? ''}'.isNotEmpty,
    agentId: '${json['agent_id'] ?? ''}',
    senderAvatar: json['sender'] is Map
        ? '${json['sender']['avatar'] ?? ''}'
        : '',
    replyTo: json['reply_to'] as String? ?? '',
    editedAt: DateTime.tryParse(json['edited_at'] as String? ?? ''),
    reactions: _reactions(json['reactions']),
    directId:
        json['direct_id'] as String? ??
        (json['users_direct_id'] as String? ?? ''),
  );

  static List<MessageReaction> _reactions(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final r in raw)
        if (r is Map)
          MessageReaction(
            userId: '${r['user_id'] ?? ''}',
            emoji: '${r['emoji'] ?? ''}',
          ),
    ].where((r) => r.emoji.isNotEmpty).toList();
  }

  static String _senderName(dynamic sender) {
    if (sender is! Map) return '';
    final name = '${sender['display_name'] ?? ''}'.trim();
    if (name.isNotEmpty) return name;
    final handle = '${sender['handle'] ?? ''}'.trim();
    return handle.isEmpty ? '' : '@$handle';
  }

  static List<String> _strings(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
    }
    return const [];
  }

  static List<UploadedFile> _attachments(dynamic raw) {
    if (raw is! List) return const [];
    final out = <UploadedFile>[];
    for (final item in raw) {
      if (item is! Map) continue;
      try {
        out.add(UploadedFile.fromJson(Map<String, dynamic>.from(item)));
      } catch (_) {}
    }
    return out;
  }
}

/// A direct/packet message from the message namespace.
class Packet {
  const Packet({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.kind,
    required this.status,
    this.body = '',
    this.payload = '',
    this.correlationId = '',
    this.repliedAt,
  });

  final String id;
  final String fromId;
  final String toId;
  final String kind; // message | ask | response
  final String status; // sent | requested | answered | failed
  final String body;
  final String payload;
  final String correlationId;
  final DateTime? repliedAt;

  bool get isAsk => kind == 'ask';
  bool get isAnswered => status == 'answered';
  bool get isRequested => status == 'requested';

  factory Packet.fromJson(Map<String, dynamic> json) => Packet(
    id: json['id'] as String? ?? '',
    fromId: json['from_id'] as String? ?? '',
    toId: json['to_id'] as String? ?? '',
    kind: json['kind'] as String? ?? 'message',
    status: json['status'] as String? ?? 'sent',
    body: json['body'] as String? ?? '',
    payload: json['payload'] as String? ?? '',
    correlationId: json['correlation_id'] as String? ?? '',
    repliedAt: DateTime.tryParse(json['replied_at'] as String? ?? ''),
  );
}

/// The other side of a direct chat: a person or an agent.
class ChatPeer {
  const ChatPeer({
    required this.id,
    this.handle = '',
    this.name = '',
    this.kind = 'user',
    this.botId = '',
    this.avatar = '',
    this.humanoid,
  });

  final String id;
  final String handle;
  final String name;

  /// "user" or "bot".
  final String kind;

  /// The bot record id when the peer is an agent (what mentions address).
  final String botId;
  final String avatar;

  /// Platform-default humanoid for an agent peer (null for people).
  final AgentHumanoid? humanoid;

  bool get isAgent => kind == 'bot';
  String get displayName => name.isNotEmpty
      ? name
      : handle.isNotEmpty
      ? '@$handle'
      : appL10n.conversation;

  factory ChatPeer.fromJson(Map<String, dynamic> json) => ChatPeer(
    id: '${json['id'] ?? ''}',
    handle: '${json['handle'] ?? ''}',
    name: '${json['display_name'] ?? ''}',
    kind: '${json['kind'] ?? 'user'}',
    botId: '${json['bot_id'] ?? ''}',
    avatar: '${json['avatar'] ?? ''}',
    humanoid: AgentHumanoid.tryParse(json['humanoid']),
  );
}

/// Whether [name] is what the node calls a person's own space. Accounts made
/// before the app was renamed from Aseman to Buddy keep "Aseman" on the node,
/// and still older ones "Saved Messages", so all three are recognised.
bool isPersonalSpaceName(String name) =>
    name == 'Buddy' || name == 'Aseman' || name == 'Saved Messages';

/// One conversation of the messenger (`users.dm_threads` for directs, or a
/// project room): a direct chat with a peer, or a room of one of the caller's
/// projects, with its latest message.
class ChatSummary {
  const ChatSummary({
    required this.spaceId,
    required this.roomId,
    this.direct = false,
    this.spaceName = '',
    this.spaceAvatar = '',
    this.roomName = '',
    this.peer,
    this.lastBody = '',
    this.lastSenderId = '',
    this.lastSenderName = '',
    this.lastAttachments = 0,
    this.updatedAt,
    this.unread = 0,
    this.working = false,
    this.role = '',
    this.pinnedAt,
    this.saved = false,
    this.home = false,
    this.blocked = false,
    this.canSend = true,
    this.typing = false,
    this.network = '',
    this.imageUrl = '',
  });

  final String spaceId;
  final String roomId;
  final bool direct;
  final String spaceName;

  /// The project's picture (a stored file's id), "" when it has none.
  final String spaceAvatar;
  final String roomName;
  final ChatPeer? peer;
  final String lastBody;
  final String lastSenderId;
  final String lastSenderName;
  final int lastAttachments;
  final DateTime? updatedAt;
  final int unread;
  final bool working;

  /// The caller's role in the chat's space ("owner", "admin", "member", ...).
  final String role;

  /// When the caller pinned the chat to the top of their list (null: not pinned).
  final DateTime? pinnedAt;

  /// The caller's personal Buddy chat: the direct chat with themselves.
  final bool saved;

  /// Whether this Direct is also the caller's home workspace (personal computer).
  final bool home;

  /// Whether the caller blocked the other side of a direct chat, and whether
  /// anyone can write in it (false when either side blocked the other).
  final bool blocked;
  final bool canSend;

  /// Whether someone else is typing in it right now.
  final bool typing;

  /// The messenger this chat is on ("whatsapp", "telegram", ...) when it is a
  /// bridged chat, "" for Decillion's own chats. A bridged chat's [roomId] is
  /// its gateway chat id and its [spaceId] is `bridge:<network>[:<workspace>]`.
  final String network;

  /// Its picture, as a URL the app can load (bridged chats only).
  final String imageUrl;

  bool get isBridged => network.isNotEmpty;
  bool get pinned => pinnedAt != null;
  bool get canManage => role == 'owner' || role == 'admin';

  /// Whether the caller may delete other people's messages: a project's
  /// managers may; in a direct chat nobody moderates the other side.
  bool get canModerate => !direct && canManage;
  String get key => '$spaceId/$roomId';

  /// Personal Buddy = home: flagged [saved]/[home], or a Direct whose space
  /// is still named Buddy / legacy "Saved Messages".
  bool get isBuddy =>
      saved || home || (direct && isPersonalSpaceName(spaceName));

  String get title => isBuddy
      ? appL10n.decillionAssistant
      : direct
      ? (peer?.displayName ?? 'Direct chat')
      : roomName;

  ChatSummary copyWith({
    DateTime? pinnedAt,
    bool clearPin = false,
    bool? blocked,
    bool? canSend,
  }) => ChatSummary(
    spaceId: spaceId,
    roomId: roomId,
    direct: direct,
    spaceName: spaceName,
    spaceAvatar: spaceAvatar,
    roomName: roomName,
    peer: peer,
    lastBody: lastBody,
    lastSenderId: lastSenderId,
    lastSenderName: lastSenderName,
    lastAttachments: lastAttachments,
    updatedAt: updatedAt,
    unread: unread,
    working: working,
    role: role,
    pinnedAt: clearPin ? null : pinnedAt ?? this.pinnedAt,
    saved: saved,
    home: home,
    blocked: blocked ?? this.blocked,
    canSend: canSend ?? this.canSend,
    typing: typing,
    network: network,
    imageUrl: imageUrl,
  );

  factory ChatSummary.fromJson(Map<String, dynamic> json) {
    final last = json['last'] is Map
        ? (json['last'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final sender = last['sender'] is Map
        ? (last['sender'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final peer = json['peer'] is Map
        ? ChatPeer.fromJson((json['peer'] as Map).cast<String, dynamic>())
        : null;
    // Decillion Expo `users.dm_threads` rows are DirectThread: peer + last
    // (from_id/to_id, no space_id/room_id). Treat those as directs.
    final isDirectThread =
        peer != null &&
        '${json['space_id'] ?? ''}'.isEmpty &&
        '${json['room_id'] ?? ''}'.isEmpty &&
        json['kind'] != 'room';
    final direct = json['kind'] == 'direct' || isDirectThread;
    final peerId = peer?.id ?? '';
    // Expo may send a file list, a count, or omit the field — never `as num?`
    // on an arbitrary JSON value (that throws and blanked the chats list).
    final lastAttachments = switch (last['attachments']) {
      final List<dynamic> list => list.length,
      final num n => n.toInt(),
      final String s => int.tryParse(s.trim()) ?? 0,
      _ => 0,
    };
    final lastAt = DateTime.tryParse(
      '${last['created_at'] ?? last['sent_at'] ?? json['updated_at'] ?? ''}',
    )?.toLocal();
    return ChatSummary(
      // Expo DMs have no space/room: key the chat by peer id.
      spaceId: '${json['space_id'] ?? ''}',
      roomId: '${json['room_id'] ?? (direct ? peerId : '')}',
      direct: direct,
      spaceName: '${json['space_name'] ?? ''}',
      spaceAvatar: '${json['space_avatar'] ?? ''}',
      roomName: '${json['room_name'] ?? ''}',
      peer: peer,
      lastBody: '${last['body'] ?? ''}',
      lastSenderId: '${sender['id'] ?? last['from_id'] ?? ''}',
      lastSenderName: sender.isNotEmpty
          ? ChatPeer.fromJson(sender).displayName
          : '',
      lastAttachments: lastAttachments,
      updatedAt: lastAt,
      unread: (json['unread'] as num?)?.toInt() ?? 0,
      working: json['working'] == true,
      role: '${json['role'] ?? ''}',
      pinnedAt: DateTime.tryParse('${json['pinned_at'] ?? ''}')?.toLocal(),
      saved:
          json['saved'] == true ||
          (direct && isPersonalSpaceName('${json['space_name'] ?? ''}')),
      home: json['home'] == true,
      blocked: json['blocked'] == true,
      canSend: json['can_send'] != false,
      typing: json['typing'] == true || json['peer_typing'] == true,
    );
  }
}

/// One superseded wording of a room message (`spaces.message_edits`).
class MessageEditVersion {
  const MessageEditVersion({
    required this.body,
    required this.at,
    this.id = '',
  });

  final String id;
  final String body;

  /// When this body was current until (replaced_at), or when the current
  /// body was last set (edited_at / created_at).
  final DateTime at;

  factory MessageEditVersion.fromJson(
    Map<String, dynamic> json,
  ) => MessageEditVersion(
    id: '${json['id'] ?? ''}',
    body: json['body'] as String? ?? '',
    at:
        DateTime.tryParse(
          '${json['replaced_at'] ?? json['edited_at'] ?? json['created_at'] ?? ''}',
        ) ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );
}

/// Current body plus earlier wording of an edited room message.
class MessageEditHistory {
  const MessageEditHistory({
    required this.messageId,
    required this.current,
    this.previous = const [],
  });

  final String messageId;
  final MessageEditVersion current;

  /// Earlier bodies, newest superseded first.
  final List<MessageEditVersion> previous;

  factory MessageEditHistory.fromJson(Map<String, dynamic> json) {
    final currentRaw = json['current'];
    final currentMap = currentRaw is Map
        ? Map<String, dynamic>.from(currentRaw)
        : <String, dynamic>{};
    return MessageEditHistory(
      messageId: json['message_id'] as String? ?? '',
      current: MessageEditVersion.fromJson(currentMap),
      previous: [
        for (final row in json['previous'] as List? ?? const [])
          if (row is Map)
            MessageEditVersion.fromJson(Map<String, dynamic>.from(row)),
      ],
    );
  }
}

/// A conversation as `spaces.message_list` (rooms) or `users.dm_list`
/// (directs) reads it: messages, who is working/typing and, for a direct chat,
/// how far the other side has read and whether anyone can write.
class RoomChatPage {
  const RoomChatPage({
    this.messages = const [],
    this.working = '',
    this.workingDetail = '',
    this.typing = const [],
    this.peerSeenAt,
    this.blocked = false,
    this.canSend = true,
    this.saved = false,
    this.hasMore = false,
  });

  final List<RoomMessage> messages;
  final String working;
  final String workingDetail;

  /// Display names of the others typing in the room now.
  final List<String> typing;
  final DateTime? peerSeenAt;
  final bool blocked;
  final bool canSend;
  final bool saved;

  /// True when older messages than [messages] still exist on the node.
  final bool hasMore;

  RoomChatPage copyWith({
    List<RoomMessage>? messages,
    String? working,
    String? workingDetail,
    List<String>? typing,
    DateTime? peerSeenAt,
    bool? blocked,
    bool? canSend,
    bool? saved,
    bool? hasMore,
  }) => RoomChatPage(
    messages: messages ?? this.messages,
    working: working ?? this.working,
    workingDetail: workingDetail ?? this.workingDetail,
    typing: typing ?? this.typing,
    peerSeenAt: peerSeenAt ?? this.peerSeenAt,
    blocked: blocked ?? this.blocked,
    canSend: canSend ?? this.canSend,
    saved: saved ?? this.saved,
    hasMore: hasMore ?? this.hasMore,
  );

  factory RoomChatPage.fromJson(Map<String, dynamic> json) => RoomChatPage(
    messages: _messages(json['messages']),
    working:
        json['working'] as String? ??
        ((json['agents_working'] is List &&
                (json['agents_working'] as List).isNotEmpty)
            ? 'working'
            : ''),
    workingDetail: json['working_detail'] as String? ?? '',
    typing: [
      for (final t in json['typing'] as List? ?? const [])
        if (t is Map) ChatPeer.fromJson(t.cast<String, dynamic>()).displayName,
      // Expo DirectConversation: peer_typing bool, not a typing list.
      if (json['peer_typing'] == true) '…',
    ],
    peerSeenAt: DateTime.tryParse(
      '${json['peer_seen_at'] ?? json['peer_read_at'] ?? ''}',
    ),
    blocked: json['blocked'] == true,
    canSend: json['can_send'] != false,
    saved: json['saved'] == true,
    hasMore: json['has_more'] == true,
  );

  /// Skip a bad row instead of blanking the whole DM (one throw → grey
  /// [ErrorWidget] over the message list in release).
  static List<RoomMessage> _messages(dynamic raw) {
    if (raw is! List) return const [];
    final out = <RoomMessage>[];
    for (final item in raw) {
      if (item is! Map) continue;
      // Widgets agents once posted into the chat (kind "ui"): tools'
      // interfaces now open on the room's desk instead.
      if (item['kind'] == 'ui') continue;
      try {
        out.add(RoomMessage.fromJson(Map<String, dynamic>.from(item)));
      } catch (_) {}
    }
    return out;
  }
}

/// Sorts room messages oldest→newest (id as tiebreaker), matching the chat UI.
List<RoomMessage> sortRoomMessages(List<RoomMessage> messages) {
  final out = [...messages];
  out.sort((a, b) {
    final c = a.createdAt.compareTo(b.createdAt);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return out;
}

/// Merges a newest [page] from `message_list` into [existing], keeping any
/// older messages already loaded and replacing the overlapping window so
/// edits and deletes in that window apply.
List<RoomMessage> mergeNewestRoomMessages(
  List<RoomMessage> existing,
  List<RoomMessage> page,
) {
  if (page.isEmpty) return existing;
  if (existing.isEmpty) return sortRoomMessages(page);
  var oldestInPage = page.first.createdAt;
  for (final m in page) {
    if (m.createdAt.isBefore(oldestInPage)) oldestInPage = m.createdAt;
  }
  // Strictly older than the page's oldest: history already scrolled into.
  // Everything from that instant onward is the page (rotations and deletes).
  final older = [
    for (final m in existing)
      if (m.createdAt.isBefore(oldestInPage)) m,
  ];
  return sortRoomMessages([...older, ...page]);
}

/// Prepends an older [page] (messages before what the client already holds).
List<RoomMessage> mergeOlderRoomMessages(
  List<RoomMessage> existing,
  List<RoomMessage> page,
) {
  if (page.isEmpty) return existing;
  final ids = {for (final m in existing) m.id};
  return sortRoomMessages([
    ...existing,
    for (final m in page)
      if (!ids.contains(m.id)) m,
  ]);
}
