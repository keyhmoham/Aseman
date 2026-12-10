import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shape.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/theme_roles.dart';
import '../../../data/models/messenger.dart';
import '../../../elpian/core/elpian_engine.dart';
import '../../../elpian/core/elpian_services.dart';
import '../../../elpian/models/elpian_node.dart';
import '../../tools/ui_kit/kit.dart';

/// The widgets a messenger plugin draws with. A plugin's answer is a tree of nodes
/// `{type, props, events}`: the types here are the chat nodes (tags, polls, cards,
/// locations, link previews); any other type is one of the app's UI kit or Flutter nodes
/// (a column, a row, text...). Every node is drawn in the app's own theme, so a plugin
/// cannot look like anything but the app.

const _icons = <String, IconData>{
  'storefront': Icons.storefront_outlined,
  'campaign': Icons.campaign_outlined,
  'reply': Icons.reply_rounded,
  'group_add': Icons.group_add_outlined,
  'contact_page': Icons.contact_page_outlined,
  'place': Icons.place_outlined,
  'poll': Icons.poll_outlined,
  'lock_clock': Icons.lock_clock_outlined,
  'report_gmailerrorred': Icons.report_gmailerrorred_outlined,
  'checklist': Icons.checklist_rounded,
  'touch_app': Icons.touch_app_outlined,
  'motion_photos_on': Icons.motion_photos_on_outlined,
  'webhook': Icons.webhook_outlined,
  'link': Icons.link_rounded,
  'info': Icons.info_outline_rounded,
  'call': Icons.call_outlined,
  'videocam': Icons.videocam_outlined,
  'timer': Icons.timer_outlined,
  'visibility_off': Icons.visibility_off_outlined,
  'auto_awesome': Icons.auto_awesome_outlined,
  'payments': Icons.payments_outlined,
  'card_giftcard': Icons.card_giftcard_outlined,
  'sticker': Icons.emoji_emotions_outlined,
  'history': Icons.history_rounded,
  'image_not_supported': Icons.image_not_supported_outlined,
  'voicemail': Icons.voicemail_outlined,
  'share': Icons.share_outlined,
  'story': Icons.auto_stories_outlined,
  'bot': Icons.smart_toy_outlined,
  'gif': Icons.gif_box_outlined,
  'attach_file': Icons.attach_file_rounded,
  'lock': Icons.lock_outline_rounded,
  'person': Icons.person_outline_rounded,
  'forum': Icons.forum_outlined,
};

IconData chatKitIcon(String name) => _icons[name] ?? Icons.info_outline_rounded;

/// A short label: "Forwarded", "Business message", "Sponsored".
class ChatTagView extends StatelessWidget {
  const ChatTagView({super.key, required this.text, this.icon = '', this.tone = 'info'});
  final String text;
  final String icon;
  final String tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (tone) {
      'warn' => AppColors.warningOf(context),
      'danger' => AppColors.dangerOf(context),
      'muted' => scheme.onSurfaceVariant,
      _ => scheme.primary,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon.isNotEmpty) ...[Icon(chatKitIcon(icon), size: 14, color: color), const SizedBox(width: 5)],
        Flexible(child: Text(text, style: TextStyle(fontSize: 12, height: 1.25, fontWeight: FontWeight.w600, color: color))),
      ]),
    );
  }
}

/// The inner surface the kit's cards sit on inside a bubble.
Widget _inner(BuildContext context, Widget child, {VoidCallback? onTap, EdgeInsets padding = const EdgeInsets.all(12)}) {
  final radius = BorderRadius.circular(AppShape.innerOf(context));
  return Material(
    color: ThemeRoles.wellFill(context).withValues(alpha: .55),
    borderRadius: radius,
    clipBehavior: Clip.antiAlias,
    child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
  );
}

/// A poll, with its votes. Tapping an option votes (a single-choice poll) or selects (a
/// multiple-choice one, then Vote); the app sends nothing itself: it tells the plugin, which
/// asks for the vote to be cast.
class ChatPollView extends StatefulWidget {
  const ChatPollView({
    super.key,
    required this.question,
    required this.answers,
    this.maxSelections = 1,
    this.voters = 0,
    this.disclosed = true,
    this.ended = false,
    this.canVote = true,
    this.onVote,
  });
  final String question;
  final List<PollAnswer> answers;
  final int maxSelections;
  final int voters;
  final bool disclosed;
  final bool ended;
  final bool canVote;
  final void Function(List<String> answerIds)? onVote;

  @override
  State<ChatPollView> createState() => _ChatPollViewState();
}

class _ChatPollViewState extends State<ChatPollView> {
  late Set<String> _picked = _mine;

  Set<String> get _mine => {for (final a in widget.answers) if (a.mine) a.id};

  @override
  void didUpdateWidget(ChatPollView old) {
    super.didUpdateWidget(old);
    // A vote that arrived (or was taken back) elsewhere replaces what was being picked.
    if (!setEquals(_mine, {for (final a in old.answers) if (a.mine) a.id})) _picked = _mine;
  }

  bool get _single => widget.maxSelections <= 1;
  bool get _open => widget.canVote && !widget.ended && widget.onVote != null;
  bool get _changed => !setEquals(_picked, _mine);

  void _tap(PollAnswer a) {
    if (!_open) return;
    if (_single) {
      final next = _picked.contains(a.id) ? <String>[] : [a.id];
      setState(() => _picked = next.toSet());
      widget.onVote!(next);
      return;
    }
    setState(() {
      if (_picked.contains(a.id)) {
        _picked.remove(a.id);
      } else if (_picked.length < widget.maxSelections) {
        _picked.add(a.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = widget.answers.fold<int>(0, (s, a) => s + a.votes);
    final showCounts = widget.disclosed || widget.ended;
    final status = widget.ended
        ? context.l10n.finalResults
        : !widget.disclosed
            ? context.l10n.resultsAreHiddenUntilThePoll
            : _single
                ? context.l10n.selectOne
                : context.l10n.selectUpTo(widget.maxSelections);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.poll_outlined, size: 18, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(widget.question, style: const TextStyle(fontSize: 15, height: 1.3, fontWeight: FontWeight.w700))),
      ]),
      const SizedBox(height: 2),
      Padding(padding: const EdgeInsetsDirectional.only(start: 26), child: Text(status, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant))),
      const SizedBox(height: 8),
      for (final a in widget.answers) _option(context, a, total, showCounts),
      if (!_single && _open)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.tonal(
              key: const ValueKey('poll-vote'),
              onPressed: _changed ? () => widget.onVote!(_picked.toList()) : null,
              child: Text(context.l10n.vote),
            ),
          ),
        ),
      if (showCounts)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(widget.voters == 1 ? context.l10n.n1PersonVoted : context.l10n.peopleVoted(widget.voters), style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
        ),
    ]);
  }

  Widget _option(BuildContext context, PollAnswer a, int total, bool showCounts) {
    final scheme = Theme.of(context).colorScheme;
    final picked = _picked.contains(a.id);
    final fraction = showCounts && total > 0 ? a.votes / total : 0.0;
    final radius = BorderRadius.circular(AppShape.controlOf(context));
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        button: _open,
        selected: picked,
        label: '${a.text}${showCounts ? ', ${a.votes} votes' : ''}',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            key: ValueKey('poll-option-${a.id}'),
            borderRadius: radius,
            onTap: _open ? () => _tap(a) : null,
            child: Stack(children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(children: [
                    Container(color: scheme.onSurface.withValues(alpha: .06)),
                    FractionallySizedBox(widthFactor: fraction.clamp(0, 1), child: Container(color: scheme.primary.withValues(alpha: .18))),
                  ]),
                ),
              ),
              Container(
                decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: picked ? scheme.primary : Colors.transparent, width: 1.5)),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                child: Row(children: [
                  Icon(
                    _single ? (picked ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded) : (picked ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded),
                    size: 19,
                    color: picked ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 9),
                  Expanded(child: Text(a.text, style: const TextStyle(fontSize: 14, height: 1.25))),
                  if (showCounts) Text('${a.votes}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A card: an icon, a title, lines, and buttons (a contact, an invitation).
class ChatCardView extends StatelessWidget {
  const ChatCardView({super.key, required this.title, this.subtitle = '', this.icon = '', this.lines = const [], this.actions = const [], this.onAction});
  final String title;
  final String subtitle;
  final String icon;
  final List<String> lines;
  final List<({String id, String label})> actions;
  final void Function(String id)? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _inner(
      context,
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: ThemeRoles.wellFill(context), shape: BoxShape.circle),
            child: Icon(chatKitIcon(icon), size: 19, color: ThemeRoles.wellInk(context)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
              if (subtitle.isNotEmpty) Text(subtitle, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
            ]),
          ),
        ]),
        for (final l in lines) Padding(padding: const EdgeInsets.only(top: 6), child: Text(l, style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant))),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(spacing: 8, runSpacing: 6, children: [
              for (final a in actions) OutlinedButton(key: ValueKey('card-action-${a.id}'), onPressed: onAction == null ? null : () => onAction!(a.id), child: Text(a.label)),
            ]),
          ),
      ]),
    );
  }
}

/// A place. No map is loaded (that would tell a map server where the person's contacts are):
/// the card names it and opens it in the person's own maps.
class ChatLocationView extends StatelessWidget {
  const ChatLocationView({super.key, required this.lat, required this.lon, this.title = 'Location', this.onOpen});
  final double lat;
  final double lon;
  final String title;
  final VoidCallback? onOpen;

  static String _coord(double v, String pos, String neg) => '${v.abs().toStringAsFixed(4)}° ${v >= 0 ? pos : neg}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _inner(
      context,
      Row(children: [
        Icon(Icons.place_rounded, color: AppColors.dangerOf(context), size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.l10n.data(title), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
            Text('${_coord(lat, 'N', 'S')}, ${_coord(lon, 'E', 'W')}', style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
          ]),
        ),
        Icon(Icons.open_in_new_rounded, size: 18, color: scheme.onSurfaceVariant),
      ]),
      onTap: onOpen,
    );
  }
}

/// A link's preview: its picture (served by the gateway), title and description.
class ChatLinkPreviewView extends StatelessWidget {
  const ChatLinkPreviewView({super.key, required this.url, this.title = '', this.description = '', this.imageUrl, this.onOpen});
  final String url;
  final String title;
  final String description;
  final String? imageUrl;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final host = Uri.tryParse(url)?.host ?? url;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: _inner(
        context,
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (imageUrl != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppShape.controlOf(context)),
                child: Image.network(imageUrl!, height: 140, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ),
          Text(host, style: TextStyle(fontSize: 11.5, color: scheme.primary, fontWeight: FontWeight.w600)),
          if (title.isNotEmpty) Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.25)),
          if (description.isNotEmpty) Text(description, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, height: 1.3, color: scheme.onSurfaceVariant)),
        ]),
        onTap: onOpen,
        padding: const EdgeInsets.all(10),
      ),
    );
  }
}

/// One large symbol (a dice roll) with a caption.
class ChatBigView extends StatelessWidget {
  const ChatBigView({super.key, required this.text, this.caption = ''});
  final String text;
  final String caption;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(text, style: const TextStyle(fontSize: 56, height: 1.1)),
        if (caption.isNotEmpty) Text(caption, style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ]);
}

// ── the engine that draws a plugin's tree ───────────────────────────────────

/// Receives what a person did with a node: the handler the node names, and the data.
typedef PluginEventSink = void Function(String handler, Map<String, dynamic> data);

int _engines = 0;

/// An engine with the app's UI kit and the chat nodes. [onEvent] gets the taps and votes.
/// [imageUrl] turns a gateway media path into something an image can load.
ElpianEngine chatKitEngine({required PluginEventSink onEvent, String? Function(String relative)? imageUrl}) {
  final engine = ElpianEngine(services: ElpianServices(appId: 'messenger-plugin-${_engines++}'));
  registerUiKit(engine);

  String? handler(ElpianNode n, String event) {
    final v = n.events?[event];
    return v is String && v.isNotEmpty ? v : null;
  }

  void emit(ElpianNode n, String event, [Map<String, dynamic> data = const {}]) {
    final h = handler(n, event);
    if (h != null) onEvent(h, data);
  }

  String s(Object? v) => v is String ? v : (v == null ? '' : '$v');
  double d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  engine.registerWidget('ChatTag', (n, _) => ChatTagView(text: s(n.props['text']), icon: s(n.props['icon']), tone: s(n.props['tone']).isEmpty ? 'info' : s(n.props['tone'])));
  engine.registerWidget('ChatBig', (n, _) => ChatBigView(text: s(n.props['text']), caption: s(n.props['caption'])));
  engine.registerWidget('ChatPoll', (n, _) {
    final answers = [
      for (final a in (n.props['answers'] as List? ?? const []))
        if (a is Map) PollAnswer(id: s(a['id']), text: s(a['text']), votes: (a['votes'] as num?)?.toInt() ?? 0, mine: a['mine'] == true),
    ];
    return ChatPollView(
      question: s(n.props['question']),
      answers: answers,
      maxSelections: (n.props['maxSelections'] as num?)?.toInt() ?? 1,
      voters: (n.props['voters'] as num?)?.toInt() ?? 0,
      disclosed: n.props['disclosed'] != false,
      ended: n.props['ended'] == true,
      canVote: n.props['canVote'] != false,
      onVote: handler(n, 'vote') == null ? null : (ids) => emit(n, 'vote', {'answers': ids}),
    );
  });
  engine.registerWidget('ChatCard', (n, _) => ChatCardView(
        title: s(n.props['title']),
        subtitle: s(n.props['subtitle']),
        icon: s(n.props['icon']),
        lines: [for (final l in (n.props['lines'] as List? ?? const [])) s(l)],
        actions: [for (final a in (n.props['actions'] as List? ?? const [])) if (a is Map) (id: s(a['id']), label: s(a['label']))],
        onAction: handler(n, 'action') == null ? null : (id) => emit(n, 'action', {'id': id}),
      ));
  engine.registerWidget('ChatLocation', (n, _) => ChatLocationView(
        lat: d(n.props['lat']),
        lon: d(n.props['lon']),
        title: s(n.props['title']).isEmpty ? appL10n.location : s(n.props['title']),
        onOpen: handler(n, 'open') == null ? null : () => emit(n, 'open'),
      ));
  engine.registerWidget('ChatLinkPreview', (n, _) {
    final image = s(n.props['image']);
    return ChatLinkPreviewView(
      url: s(n.props['url']),
      title: s(n.props['title']),
      description: s(n.props['description']),
      imageUrl: image.isEmpty ? null : imageUrl?.call(image),
      onOpen: handler(n, 'open') == null ? null : () => emit(n, 'open', {'url': s(n.props['url'])}),
    );
  });
  return engine;
}

/// Draws one node of a plugin's answer. The engine is made once per view; a node that fails
/// to build draws a small error box instead of taking the chat down.
class PluginNodeView extends StatefulWidget {
  const PluginNodeView({super.key, required this.node, required this.onEvent, this.imageUrl});
  final Map<String, dynamic> node;
  final PluginEventSink onEvent;
  final String? Function(String relative)? imageUrl;

  @override
  State<PluginNodeView> createState() => _PluginNodeViewState();
}

class _PluginNodeViewState extends State<PluginNodeView> {
  late final ElpianEngine _engine = chatKitEngine(onEvent: (h, d) => widget.onEvent(h, d), imageUrl: (r) => widget.imageUrl?.call(r));

  @override
  Widget build(BuildContext context) => _engine.renderFromJson(widget.node);
}

/// Spacing the kit's views leave between a message's pieces.
const double chatKitGap = AppSpacing.xs;
