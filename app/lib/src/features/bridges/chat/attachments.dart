import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/messenger.dart';
import '../../../shared/widgets/app_form.dart';

/// A file the person chose to send.
class PickedAttachment {
  const PickedAttachment({required this.bytes, required this.name, required this.mime});
  final Uint8List bytes;
  final String name;
  final String mime;
}

/// How a file is chosen. A test gives its own.
typedef AttachmentPicker = Future<PickedAttachment?> Function(AttachmentKind kind);

enum AttachmentKind { media, file }

const _extMime = {
  'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'gif': 'image/gif', 'webp': 'image/webp', 'heic': 'image/heic',
  'mp4': 'video/mp4', 'mov': 'video/quicktime', 'webm': 'video/webm', 'mkv': 'video/x-matroska',
  'mp3': 'audio/mpeg', 'm4a': 'audio/mp4', 'ogg': 'audio/ogg', 'opus': 'audio/ogg', 'wav': 'audio/wav', 'aac': 'audio/aac',
  'pdf': 'application/pdf', 'zip': 'application/zip', 'txt': 'text/plain', 'csv': 'text/csv', 'json': 'application/json',
  'doc': 'application/msword', 'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xls': 'application/vnd.ms-excel', 'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
};

/// The media type of a file name; octet-stream when it is not known.
String mimeOfName(String name) => _extMime[name.contains('.') ? name.split('.').last.toLowerCase() : ''] ?? 'application/octet-stream';

/// The app's own picker: the system file dialog.
Future<PickedAttachment?> pickAttachment(AttachmentKind kind) async {
  final XFile? f = await openFile(acceptedTypeGroups: [
    if (kind == AttachmentKind.media)
      XTypeGroup(label: appL10n.photosAndVideos, extensions: ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'mp4', 'mov', 'webm'], mimeTypes: ['image/*', 'video/*'], uniformTypeIdentifiers: ['public.image', 'public.movie']),
  ]);
  if (f == null) return null;
  final bytes = await f.readAsBytes();
  final name = f.name.isEmpty ? 'file' : f.name;
  final mime = (f.mimeType != null && f.mimeType!.isNotEmpty) ? f.mimeType! : mimeOfName(name);
  return PickedAttachment(bytes: bytes, name: name, mime: mime);
}

/// Why a file cannot be sent to this chat, or null when it can.
String? attachmentProblem(PickedAttachment a, BridgedCaps caps, String platformName) {
  if (!caps.files) return '$platformName does not take files in this chat.';
  if (caps.maxFileBytes > 0 && a.bytes.length > caps.maxFileBytes) {
    final mb = (caps.maxFileBytes / (1 << 20)).toStringAsFixed(caps.maxFileBytes >= 10 << 20 ? 0 : 1);
    return appL10n.thatFileIsTooBigFor(platformName, mb);
  }
  if (a.bytes.isEmpty) return 'That file is empty.';
  return null;
}

/// What a person typed into the poll form.
class PollDraft {
  const PollDraft({required this.question, required this.answers, required this.multiple, required this.hidden});
  final String question;
  final List<String> answers;
  final bool multiple;
  final bool hidden;
}

/// The poll form, with the limits the chat's bridge states (how many options, how long each).
Future<PollDraft?> showPollForm(BuildContext context, BridgedCaps caps) => showAppForm<PollDraft>(context, _PollForm(caps: caps));

class _PollForm extends StatefulWidget {
  const _PollForm({required this.caps});
  final BridgedCaps caps;
  @override
  State<_PollForm> createState() => _PollFormState();
}

class _PollFormState extends State<_PollForm> {
  final _question = TextEditingController();
  final _options = [TextEditingController(), TextEditingController()];
  bool _multiple = false;
  bool _hidden = false;

  int get _max => widget.caps.pollMaxOptions > 0 ? widget.caps.pollMaxOptions : 12;

  @override
  void dispose() {
    _question.dispose();
    for (final c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _answers => [for (final c in _options) if (c.text.trim().isNotEmpty) c.text.trim()];
  bool get _valid => _question.text.trim().isNotEmpty && _answers.length >= 2 && _answers.toSet().length == _answers.length;

  @override
  Widget build(BuildContext context) {
    final caps = widget.caps;
    final maxLen = caps.pollOptionMaxLength > 0 ? caps.pollOptionMaxLength : null;
    final dup = _answers.length != _answers.toSet().length;
    return AppFormFrame(
      icon: Icons.poll_rounded,
      title: context.l10n.newPoll,
      subtitle: context.l10n.peopleInTheChatCanVote,
      submit: context.l10n.sendPoll,
      onSubmit: _valid
          ? () => Navigator.pop(context, PollDraft(question: _question.text.trim(), answers: _answers, multiple: caps.pollMultipleOnly || _multiple, hidden: _hidden && caps.pollHiddenVotes))
          : null,
      children: [
        TextField(key: const ValueKey('poll-question'), controller: _question, onChanged: (_) => setState(() {}), textCapitalization: TextCapitalization.sentences, maxLength: 255, decoration: InputDecoration(labelText: context.l10n.question)),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < _options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(children: [
                Expanded(child: TextField(key: ValueKey('poll-option-$i'), controller: _options[i], onChanged: (_) => setState(() {}), maxLength: maxLen, buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null, decoration: InputDecoration(labelText: context.l10n.option(i + 1)))),
                if (_options.length > 2) IconButton(tooltip: context.l10n.removeOption(i + 1), icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _options.removeAt(i).dispose())),
              ]),
            ),
          if (dup) Text(context.l10n.twoOptionsAreTheSame, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
          if (_options.length < _max) TextButton.icon(key: const ValueKey('poll-add'), onPressed: () => setState(() => _options.add(TextEditingController())), icon: const Icon(Icons.add_rounded), label: Text(context.l10n.addOption)),
        ]),
        Column(children: [
          if (!caps.pollMultipleOnly) SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.l10n.allowSeveralAnswers), value: _multiple, onChanged: (v) => setState(() => _multiple = v)),
          if (caps.pollHiddenVotes) SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.l10n.hideResultsUntilThePollEnds), value: _hidden, onChanged: (v) => setState(() => _hidden = v)),
        ]),
      ],
    );
  }
}
