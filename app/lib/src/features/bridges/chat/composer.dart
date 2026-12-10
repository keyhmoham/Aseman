import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_shape.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/theme_chrome.dart';
import '../../../data/models/messenger.dart';
import 'timeline.dart';

/// What is being written in answer to, or in place of, another message.
class ComposerContext {
  const ComposerContext.reply(this.message) : editing = false;
  const ComposerContext.edit(this.message) : editing = true;
  final BridgedMessage message;
  final bool editing;
}

/// The floating, rounded bar at the bottom of a chat (the Decillion composer): the attach menu, the text field (as many lines as the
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

  /// Same measures as the Decillion composer: a 56px one-line bar whose buttons are 40px.
  static const double _barHeight = 56;
  static const double _buttonSize = 40;

  ButtonStyle _buttonStyle({Color? background, Color? foreground}) => IconButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: const Size(_buttonSize, _buttonSize),
        maximumSize: const Size(_buttonSize, _buttonSize),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shell = ThemeChrome.inputShell(context, elevated: true);
    final max = chat.caps.maxText;
    final c = replyContext;
    final editing = c?.editing == true;
    // Floats like the Decillion bar: inset from the edges, rounded, lifted off the page.
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
        child: Material(
          color: shell.color,
          elevation: shell.elevation,
          shadowColor: Colors.black.withValues(alpha: .25),
          borderRadius: shell.radius,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: math.max(6.0, shell.padding.left * 0.75), vertical: c != null ? 6 : 0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (c != null)
                Container(
                  key: const ValueKey('composer-context'),
                  margin: const EdgeInsets.fromLTRB(4, 2, 4, 6),
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 4, 6),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppShape.innerOf(context)),
                    border: BorderDirectional(start: BorderSide(color: scheme.primary, width: 3)),
                  ),
                  child: Row(children: [
                    Icon(c.editing ? Icons.edit_outlined : Icons.reply_rounded, size: 18, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.editing ? context.l10n.editingMessage : context.l10n.replyTo2(c.message.sender.me ? 'yourself' : c.message.sender.name), style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800, fontSize: 12)),
                        Text(previewOf(c.message), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                      ]),
                    ),
                    IconButton(tooltip: context.l10n.cancel, visualDensity: VisualDensity.compact, onPressed: onClearContext, icon: const Icon(Icons.close_rounded, size: 18)),
                  ]),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _barHeight),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, spacing: AppSpacing.xs, children: [
                  if (canAttach && !editing)
                    IconButton(key: const ValueKey('attach'), tooltip: context.l10n.attach, style: _buttonStyle(), onPressed: sending ? null : onAttach, icon: const Icon(Icons.add_rounded, size: 20)),
                  if (onAsk != null)
                    IconButton(
                      key: const ValueKey('ask-agent'),
                      tooltip: context.l10n.askAnAgentOnlyYouSee,
                      onPressed: onAsk,
                      icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                      style: _buttonStyle(background: scheme.tertiaryContainer, foreground: scheme.onTertiaryContainer),
                    ),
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
                        style: const TextStyle(fontSize: 15),
                        decoration: InputDecoration(
                          hintText: editing ? context.l10n.editMessage : context.l10n.message3(platformName),
                          hintMaxLines: 1,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, v, _) {
                      final empty = v.text.trim().isEmpty;
                      return IconButton.filled(
                        key: const ValueKey('send'),
                        tooltip: editing ? context.l10n.saveEdit : context.l10n.sendTo(platformName),
                        style: _buttonStyle(),
                        onPressed: sending || empty ? null : onSend,
                        icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(editing ? Icons.check_rounded : Icons.send_rounded, size: 20),
                      );
                    },
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
