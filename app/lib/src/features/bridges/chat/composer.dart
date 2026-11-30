import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/messenger.dart';
import 'timeline.dart';

/// What is being written in answer to, or in place of, another message.
class ComposerContext {
  const ComposerContext.reply(this.message) : editing = false;
  const ComposerContext.edit(this.message) : editing = true;
  final BridgedMessage message;
  final bool editing;
}

/// The bar at the bottom of a chat: the attach menu, the text field (as many lines as the
/// person writes, up to the network's limit), the agent button and Send.
///
/// Two buttons, never one: **Send** goes to the network; **Ask** goes to the person's agents
/// and nothing of it is sent.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.focus,
    required this.chat,
    required this.platformName,
    required this.sending,
    required this.onSend,
    required this.onAttach,
    this.replyContext,
    this.onClearContext,
    this.onAsk,
    this.canAttach = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final BridgedChat chat;
  final String platformName;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final ComposerContext? replyContext;
  final VoidCallback? onClearContext;
  final VoidCallback? onAsk;
  final bool canAttach;
  final VoidCallback? onChanged;

  bool get _desktopEnter {
    if (kIsWeb) return true;
    return defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final max = chat.caps.maxText;
    final c = replyContext;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (c != null)
            Container(
              key: const ValueKey('composer-context'),
              margin: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, 0),
              padding: const EdgeInsets.fromLTRB(AppSpacing.sm, 6, 4, 6),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppSpacing.sm),
                border: Border(left: BorderSide(color: scheme.primary, width: 3)),
              ),
              child: Row(children: [
                Icon(c.editing ? Icons.edit_rounded : Icons.reply_rounded, size: 18, color: scheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.editing ? 'Editing message' : 'Reply to ${c.message.sender.me ? 'yourself' : c.message.sender.name}', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700, fontSize: 12.5)),
                    Text(previewOf(c.message), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
                  ]),
                ),
                IconButton(tooltip: 'Cancel', visualDensity: VisualDensity.compact, onPressed: onClearContext, icon: const Icon(Icons.close_rounded, size: 20)),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (canAttach && c?.editing != true) IconButton(key: const ValueKey('attach'), tooltip: 'Attach', onPressed: sending ? null : onAttach, icon: const Icon(Icons.add_circle_outline_rounded)),
              if (onAsk != null)
                IconButton(
                  key: const ValueKey('ask-agent'),
                  tooltip: 'Ask an agent (only you see this)',
                  onPressed: onAsk,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  style: IconButton.styleFrom(backgroundColor: scheme.tertiaryContainer, foregroundColor: scheme.onTertiaryContainer),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: Focus(
                  onKeyEvent: (node, event) {
                    if (_desktopEnter && event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.enter && !HardwareKeyboard.instance.isShiftPressed && !HardwareKeyboard.instance.isControlPressed) {
                      if (controller.text.trim().isNotEmpty && !sending) onSend();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    key: const ValueKey('composer'),
                    controller: controller,
                    focusNode: focus,
                    minLines: 1,
                    maxLines: 6,
                    onChanged: (_) => onChanged?.call(),
                    maxLength: max > 0 ? max : null,
                    buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                        maxLength != null && currentLength > maxLength * .8 ? Text('$currentLength / $maxLength', style: TextStyle(fontSize: 11, color: currentLength >= maxLength ? scheme.error : scheme.onSurfaceVariant)) : null,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: c?.editing == true ? 'Edit message' : 'Message $platformName',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, v, _) {
                  final empty = v.text.trim().isEmpty;
                  return IconButton.filled(
                    key: const ValueKey('send'),
                    tooltip: c?.editing == true ? 'Save edit' : 'Send to $platformName',
                    onPressed: sending || empty ? null : onSend,
                    icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(c?.editing == true ? Icons.check_rounded : Icons.send_rounded),
                  );
                },
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
