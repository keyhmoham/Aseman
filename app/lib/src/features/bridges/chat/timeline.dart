import '../../../core/l10n/l10n.dart';
import '../../../data/models/messenger.dart';
import '../../../data/repositories/agent_overlay_repository.dart';

/// What a chat's list is made of, oldest first: messages grouped by who sent them, day
/// separators, and the person's own agent exchanges, which sit in the same time order
/// but are never messages.
sealed class TimelineEntry {
  const TimelineEntry();
  int get time;
}

class DayEntry extends TimelineEntry {
  const DayEntry(this.day);
  final DateTime day;
  @override
  int get time => day.millisecondsSinceEpoch;
}

class MessageEntry extends TimelineEntry {
  const MessageEntry(this.message, {required this.first, required this.last, this.replied});
  final BridgedMessage message;

  /// First of a run by one sender: the name (in a group) and the avatar go here.
  final bool first;

  /// Last of a run: the avatar is drawn here, and the bubble gets its tail.
  final bool last;
  final BridgedMessage? replied;
  @override
  int get time => message.ts;
}

/// "N unread messages": where the person stopped reading.
class UnreadEntry extends TimelineEntry {
  const UnreadEntry(this.count, this.at);
  final int count;
  final int at;
  @override
  int get time => at;
}

class AgentEntry extends TimelineEntry {
  const AgentEntry(this.exchange);
  final AgentExchange exchange;
  @override
  int get time => exchange.startedAt.millisecondsSinceEpoch;
}

/// A run of one sender's messages ends after this long a silence.
const Duration groupGap = Duration(minutes: 5);

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Builds the list. [messages] may be in any order; the result is oldest first.
List<TimelineEntry> buildTimeline(List<BridgedMessage> messages, {List<AgentExchange> exchanges = const [], int unread = 0}) {
  final sorted = [...messages]..sort((a, b) => a.ts.compareTo(b.ts));
  final byId = {for (final m in sorted) m.id: m};
  final raw = <TimelineEntry>[
    for (var i = 0; i < sorted.length; i++) MessageEntry(sorted[i], first: true, last: true, replied: byId[sorted[i].replyTo]),
    for (final e in exchanges) AgentEntry(e),
  ]..sort((a, b) => a.time.compareTo(b.time));

  // The first unread message is the nth message from the newest that someone else sent.
  String? firstUnread;
  if (unread > 0) {
    var seen = 0;
    for (var i = sorted.length - 1; i >= 0; i--) {
      if (sorted[i].sender.me) continue;
      seen++;
      if (seen == unread) {
        firstUnread = sorted[i].id;
        break;
      }
    }
    // More unread than loaded: the divider goes before everything that is loaded.
    if (firstUnread == null && seen > 0) firstUnread = sorted.firstWhere((m) => !m.sender.me).id;
  }

  final out = <TimelineEntry>[];
  DateTime? day;
  for (var i = 0; i < raw.length; i++) {
    final e = raw[i];
    final at = DateTime.fromMillisecondsSinceEpoch(e.time);
    if (day == null || !sameDay(day, at)) {
      day = DateTime(at.year, at.month, at.day);
      out.add(DayEntry(day));
    }
    if (e is MessageEntry && e.message.id == firstUnread) {
      var count = 0;
      for (final m in sorted) {
        if (m.ts >= e.message.ts && !m.sender.me) count++;
      }
      out.add(UnreadEntry(count, e.time));
    }
    if (e is! MessageEntry) {
      out.add(e);
      continue;
    }
    bool joins(TimelineEntry? other) =>
        other is MessageEntry &&
        other.message.sender.id == e.message.sender.id &&
        other.message.sender.me == e.message.sender.me &&
        (other.message.ts - e.message.ts).abs() < groupGap.inMilliseconds &&
        sameDay(DateTime.fromMillisecondsSinceEpoch(other.message.ts), at) &&
        !_isNotice(other.message) &&
        !_isNotice(e.message);
    final first = !joins(i > 0 ? raw[i - 1] : null);
    final last = !joins(i + 1 < raw.length ? raw[i + 1] : null);
    out.add(MessageEntry(e.message, first: first, last: last, replied: e.replied));
  }
  return out;
}

bool _isNotice(BridgedMessage m) => m.kind == 'notice' && m.sender.id.isEmpty;

/// "Today", "Yesterday", a weekday for the last week, else the date.
String dayLabel(DateTime day, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final d = DateTime(day.year, day.month, day.day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return appL10n.today;
  if (diff == 1) return appL10n.yesterday;
  const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  if (diff > 1 && diff < 7) return appL10n.data(weekdays[d.weekday - 1]);
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${appL10n.data(months[d.month - 1])} ${d.day}${d.year == n.year ? '' : ', ${d.year}'}';
}

String clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// A short line standing for a message (a reply quote, a chat list line, a draft banner).
String previewOf(BridgedMessage m) {
  if (m.redacted) return appL10n.deletedMessage;
  if (m.poll != null) return '📊 ${m.poll!.question}';
  final body = m.body.trim().replaceAll(RegExp(r'\s+'), ' ');
  switch (m.kind) {
    case 'image':
      return body.isEmpty || body == m.media?.name ? appL10n.photo2 : '📷 $body';
    case 'video':
      return body.isEmpty || body == m.media?.name ? appL10n.video3 : '🎬 $body';
    case 'audio':
      return (m.media?.voice ?? false) ? appL10n.voiceMessage : '🎵 ${m.media?.name.isNotEmpty == true ? m.media!.name : 'Audio'}';
    case 'file':
      return '📎 ${m.media?.name.isNotEmpty == true ? m.media!.name : 'File'}';
    case 'sticker':
      return appL10n.sticker;
    case 'location':
      return appL10n.location2;
  }
  return body;
}

/// Messages whose text, sender or file name contain [query] (case-insensitive), newest first.
List<BridgedMessage> searchMessages(List<BridgedMessage> messages, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  final hits = [
    for (final m in messages)
      if (!m.redacted && ('${m.body}\n${m.sender.name}\n${m.media?.name ?? ''}\n${m.poll?.question ?? ''}').toLowerCase().contains(q)) m,
  ]..sort((a, b) => b.ts.compareTo(a.ts));
  return hits;
}

/// Whether [m] may still be edited, by what the bridge says about its edit window.
bool canEditNow(BridgedMessage m, BridgedCaps caps, {DateTime? now}) {
  if (!m.sender.me || !caps.edit || m.redacted || m.kind != 'text' || m.poll != null) return false;
  if (caps.editMaxAgeSeconds > 0) {
    final age = (now ?? DateTime.now()).difference(m.at).inSeconds;
    if (age > caps.editMaxAgeSeconds) return false;
  }
  return true;
}

/// Whether [m] may still be deleted for everyone.
bool canDeleteNow(BridgedMessage m, BridgedCaps caps, {DateTime? now}) {
  if (!m.sender.me || !caps.delete || m.redacted) return false;
  if (caps.deleteMaxAgeSeconds > 0) {
    final age = (now ?? DateTime.now()).difference(m.at).inSeconds;
    if (age > caps.deleteMaxAgeSeconds) return false;
  }
  return true;
}

/// The quick reactions a bridge allows: its own list when it has one, else the usual six.
List<String> quickReactions(BridgedCaps caps) {
  const usual = ['👍', '❤️', '😂', '😮', '😢', '🙏'];
  if (caps.allowedReactions.isEmpty) return usual;
  final allowed = caps.allowedReactions.toSet();
  final fromUsual = [for (final e in usual) if (allowed.contains(e)) e];
  return fromUsual.length >= 3 ? fromUsual : caps.allowedReactions.take(6).toList();
}
