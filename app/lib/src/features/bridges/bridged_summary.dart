import '../../data/models/messenger.dart';
import '../../data/models/space.dart';

/// A bridged chat as a row of the Chats list: the same [ChatSummary] Decillion's
/// own chats are, so the list's search, ordering, unread counts and open-beside
/// layout treat both alike.
///
/// A chat inside a workspace (a Discord server, a Slack workspace) is a room of
/// that workspace, which the list groups as it groups a project. Every other
/// chat (a person, or a WhatsApp or Telegram group) is a row of its own.
ChatSummary summaryOfBridged(
  BridgedChat c, {
  String imageUrl = '',
  DateTime? now,
}) {
  final inWorkspace = c.workspace.isNotEmpty && c.kind != 'dm';
  final last = c.last;
  return ChatSummary(
    spaceId: inWorkspace ? 'bridge:${c.platform}:${c.workspace}' : 'bridge:${c.platform}',
    roomId: c.id,
    // "Direct" is how the list decides between a row of its own and a project's
    // room: a group with no workspace is a row of its own.
    direct: !inWorkspace,
    spaceName: inWorkspace ? c.workspace : '',
    roomName: c.title,
    peer: inWorkspace ? null : ChatPeer(id: 'bridge:${c.platform}:${c.id}', name: c.title),
    lastBody: last == null ? '' : previewOf(last),
    lastSenderId: last == null || !last.sender.me ? '' : '@me',
    lastSenderName: last == null ? '' : (last.sender.me ? 'You' : last.sender.name),
    lastAttachments: 0,
    updatedAt: c.activityAt > 0 ? DateTime.fromMillisecondsSinceEpoch(c.activityAt) : null,
    unread: c.unread,
    canSend: !c.blocked && !c.request,
    blocked: c.blocked,
    network: c.platform,
    imageUrl: imageUrl,
  );
}

/// What a message is called in a list that has one line for it.
String previewOf(BridgedMessage m) {
  if (m.redacted) return 'Message deleted';
  switch (m.kind) {
    case 'image':
      return m.body.isEmpty || m.body.startsWith('image') ? '📷 Photo' : '📷 ${m.body}';
    case 'video':
      return '🎞 Video';
    case 'audio':
      return '🎤 Voice message';
    case 'sticker':
      return 'Sticker';
    case 'location':
      return '📍 Location';
    case 'file':
      return m.body.isEmpty ? '📎 File' : '📎 ${m.body}';
    default:
      return m.body;
  }
}
