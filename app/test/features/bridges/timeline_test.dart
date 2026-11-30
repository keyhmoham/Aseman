import 'package:aseman/src/data/models/messenger.dart';
import 'package:aseman/src/features/bridges/chat/timeline.dart';
import 'package:flutter_test/flutter_test.dart';

BridgedMessage m(String id, int ts, {String from = 'a', bool me = false, String kind = 'text', String body = 'hi', String reply = '', BridgedMedia? media, BridgedPoll? poll, bool redacted = false}) =>
    BridgedMessage(id: id, chatId: 'c', sender: BridgedSender(id: from, name: from, me: me), kind: kind, body: body, ts: ts, replyTo: reply, media: media, poll: poll, redacted: redacted);

final t0 = DateTime(2026, 5, 10, 10).millisecondsSinceEpoch;
int min(int n) => t0 + n * 60 * 1000;

void main() {
  unreadTests();
  test('one sender within five minutes is one run; a gap, another sender or another day breaks it', () {
    final tl = buildTimeline([m('1', min(0)), m('2', min(1)), m('3', min(2)), m('4', min(30)), m('5', min(31), from: 'b'), m('6', min(32), from: 'b', me: true)]);
    final msgs = tl.whereType<MessageEntry>().toList();
    expect([for (final e in msgs) (e.message.id, e.first, e.last)], [
      ('1', true, false),
      ('2', false, false),
      ('3', false, true),
      ('4', true, true),
      ('5', true, true),
      ('6', true, true),
    ]);
  });

  test('a day separator precedes the first message of each day', () {
    final next = DateTime(2026, 5, 11, 9).millisecondsSinceEpoch;
    final tl = buildTimeline([m('1', min(0)), m('2', next)]);
    expect(tl.map((e) => e.runtimeType.toString()).toList(), ['DayEntry', 'MessageEntry', 'DayEntry', 'MessageEntry']);
    expect((tl[2] as DayEntry).day, DateTime(2026, 5, 11));
  });

  test('input order does not matter; the result is oldest first and a reply finds its target', () {
    final tl = buildTimeline([m('2', min(1), reply: '1'), m('1', min(0), from: 'b')]);
    final msgs = tl.whereType<MessageEntry>().toList();
    expect(msgs.map((e) => e.message.id), ['1', '2']);
    expect(msgs[1].replied?.id, '1');
  });

  test('dayLabel', () {
    final now = DateTime(2026, 5, 10, 12);
    expect(dayLabel(DateTime(2026, 5, 10), now: now), 'Today');
    expect(dayLabel(DateTime(2026, 5, 9), now: now), 'Yesterday');
    expect(dayLabel(DateTime(2026, 5, 6), now: now), 'Wednesday');
    expect(dayLabel(DateTime(2026, 4, 1), now: now), 'Apr 1');
    expect(dayLabel(DateTime(2025, 4, 1), now: now), 'Apr 1, 2025');
  });

  test('previewOf names what a message without text is', () {
    expect(previewOf(m('1', 1, kind: 'image', body: 'p.jpg', media: const BridgedMedia(url: 'u', name: 'p.jpg'))), '📷 Photo');
    expect(previewOf(m('1', 1, kind: 'audio', body: '', media: const BridgedMedia(url: 'u', voice: true))), '🎤 Voice message');
    expect(previewOf(m('1', 1, kind: 'text', body: 'Q?', poll: const BridgedPoll(question: 'Lunch?', answers: []))), '📊 Lunch?');
    expect(previewOf(m('1', 1, redacted: true)), 'Deleted message');
    expect(previewOf(m('1', 1, body: 'a\n\n  b')), 'a b');
  });

  test('search finds text, sender and file names, newest first, and skips deleted messages', () {
    final list = [m('1', 1, body: 'Invoice due'), m('2', 3, from: 'Dana', body: 'x'), m('3', 2, kind: 'file', body: '', media: const BridgedMedia(url: 'u', name: 'invoice.pdf')), m('4', 4, body: 'invoice', redacted: true)];
    expect(searchMessages(list, 'invoice').map((e) => e.id), ['3', '1']);
    expect(searchMessages(list, 'dana').map((e) => e.id), ['2']);
    expect(searchMessages(list, '  '), isEmpty);
  });

  group('windows', () {
    const caps = BridgedCaps(edit: true, delete: true, editMaxAgeSeconds: 900, deleteMaxAgeSeconds: 3600);
    final sent = BridgedMessage(id: '1', chatId: 'c', sender: const BridgedSender(id: 'me', name: 'me', me: true), kind: 'text', body: 'x', ts: DateTime(2026, 5, 10, 10).millisecondsSinceEpoch);
    test('WhatsApp-style 15 minute edit window and one hour delete window', () {
      expect(canEditNow(sent, caps, now: DateTime(2026, 5, 10, 10, 14)), isTrue);
      expect(canEditNow(sent, caps, now: DateTime(2026, 5, 10, 10, 16)), isFalse);
      expect(canDeleteNow(sent, caps, now: DateTime(2026, 5, 10, 10, 59)), isTrue);
      expect(canDeleteNow(sent, caps, now: DateTime(2026, 5, 10, 11, 1)), isFalse);
    });
    test('no limit when the bridge states none; never for others\' messages or when unsupported', () {
      const open = BridgedCaps(edit: true, delete: true);
      expect(canEditNow(sent, open, now: DateTime(2030)), isTrue);
      expect(canEditNow(sent, const BridgedCaps(), now: DateTime(2026)), isFalse);
      const theirs = BridgedMessage(id: '2', chatId: 'c', sender: BridgedSender(id: 'x', name: 'x'), kind: 'text', body: 'x', ts: 1);
      expect(canEditNow(theirs, open), isFalse);
      expect(canDeleteNow(theirs, open), isFalse);
    });
  });

  test('quick reactions follow what the bridge allows', () {
    expect(quickReactions(const BridgedCaps()), ['👍', '❤️', '😂', '😮', '😢', '🙏']);
    expect(quickReactions(const BridgedCaps(allowedReactions: ['👍', '❤️', '😂'])), ['👍', '❤️', '😂']);
    expect(quickReactions(const BridgedCaps(allowedReactions: ['🔥', '✅'])), ['🔥', '✅']);
  });
}

void unreadTests() {
  group('unread divider', () {
    test('goes before the nth message from the newest that someone else sent', () {
      final tl = buildTimeline([m('1', min(0), from: 'b'), m('2', min(1), from: 'b'), m('3', min(2), me: true, from: 'me'), m('4', min(3), from: 'b')], unread: 2);
      final kinds = [for (final e in tl) e is UnreadEntry ? 'U${e.count}' : (e is MessageEntry ? e.message.id : 'D')];
      expect(kinds, ['D', '1', 'U2', '2', '3', '4']);
    });
    test('more unread than loaded puts the divider before everything', () {
      final tl = buildTimeline([m('1', min(0), from: 'b'), m('2', min(1), from: 'b')], unread: 30);
      expect(tl[1], isA<UnreadEntry>());
    });
    test('none unread, none drawn', () {
      expect(buildTimeline([m('1', 1, from: 'b')]).whereType<UnreadEntry>(), isEmpty);
    });
  });
}
