import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/l10n.dart';
import '../../core/network/messenger_gateway.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_chrome.dart';
import '../../data/models/messenger.dart';
import '../../data/repositories/agent_overlay_repository.dart';
import '../../data/repositories/messenger_repository.dart';
import '../../shared/widgets/app_form.dart';
import '../../shared/widgets/floating_chat_header.dart';
import '../../shared/widgets/overlay_panels.dart';
import '../messenger/presentation/chat_page.dart' show ChatAvatar;
import 'agent_reply.dart';
import 'agent_widgets.dart';
import 'bridged_summary.dart';
import 'chat/attachments.dart';
import 'chat/composer.dart';
import 'chat/message_actions.dart';
import 'chat/message_bubble.dart';
import 'chat/timeline.dart';
import 'groups/group_info_page.dart';
import 'plugins/plugin_contract.dart';
import 'plugins/plugin_host.dart';

/// One chat of a connected messenger.
///
/// Two things sit in the same scroll and are told apart at a glance: the chat's own
/// bubbles (what the network has, and what the person sends there), and the agent cards
/// (what the person asked their agents, kept by Decillion and never sent). Two buttons,
/// never one: **Send** goes to the network, **Ask an agent** goes to the person's agents.
///
/// What each network can do comes from the chat's own capabilities (the bridge states them),
/// so a button the network cannot honour is not there. What a network adds on top (polls,
/// previews, labels) is drawn by that network's plugin.
class BridgedChatPage extends StatefulWidget {
  const BridgedChatPage({
    super.key,
    required this.repo,
    required this.api,
    required this.chatId,
    this.agents,
    this.platformName,
    this.plugins,
    this.richHost = const AgentRichHost(),
    this.deskBuilder,
    this.pickFile,
    this.openUrl,
    this.embedded = false,
  });
  final MessengerRepository repo;
  final MessengerApi api;
  final String chatId;

  /// Null hides everything about agents.
  final AgentApi? agents;
  final String? platformName;

  /// What draws each network's own message features; without it every message is drawn by the app.
  final MessengerPluginHost? plugins;

  /// How an agent's reply reaches the node's features (cards that act, delivered files and pages).
  final AgentRichHost richHost;

  /// Draws the desk of the agent thread's room (pages, Elpian reports and the computer the agents put
  /// there). Null: no desk is offered. It is offered only once the node has said where the thread is.
  final Widget Function(BuildContext context, String spaceId, String roomId, String title)? deskBuilder;

  /// How a file is chosen (the system dialog); a test gives its own.
  final AttachmentPicker? pickFile;

  /// How a link is opened (the system browser); a test gives its own.
  final Future<void> Function(Uri url)? openUrl;

  /// In the pane beside the chats list: no back button of its own, like a direct chat there.
  final bool embedded;

  @override
  State<BridgedChatPage> createState() => _BridgedChatPageState();
}

class _BridgedChatPageState extends State<BridgedChatPage> {
  /// What was typed and not sent, per chat, until the app closes.
  static final Map<String, String> _drafts = {};

  final _composer = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _query = TextEditingController();
  final Map<String, GlobalKey> _keys = {};
  AgentChatController? _agent;
  ComposerContext? _ctx;
  String _stash = '';
  bool _sending = false;
  bool _showJump = false;

  /// How far the floating header has collapsed (0 expanded → 1 collapsed), set by the scroll.
  double _collapse = 0;

  final Set<String> _selected = {};
  bool _searching = false;
  List<BridgedMessage> _hits = const [];
  int _hit = 0;
  String? _highlight;
  Timer? _highlightTimer;
  late final int _unreadAtOpen;
  String _lastSeen = '';
  bool _prefetching = false;

  bool get _selecting => _selected.isNotEmpty;
  BridgedChat? get _chat => widget.repo.chat(widget.chatId);

  String get _platformName {
    final chat = _chat;
    if (widget.platformName != null) return widget.platformName!;
    for (final p in widget.repo.platforms) {
      if (p.id == chat?.platform) return p.name;
    }
    return chat?.platform ?? context.l10n.theChat;
  }

  @override
  void initState() {
    super.initState();
    _unreadAtOpen = _chat?.unread ?? 0;
    _composer.text = _drafts[widget.chatId] ?? '';
    _composer.addListener(_saveDraft);
    widget.repo.addListener(_changed);
    widget.plugins?.addListener(_changed);
    widget.repo.watch(widget.chatId);
    unawaited(widget.repo.openChat(widget.chatId));
    unawaited(widget.plugins?.ensureLoaded());
    final chat = _chat;
    final agents = widget.agents;
    if (agents != null && chat != null) {
      _agent = AgentChatController(agents, platform: chat.platform, chatId: chat.id)..addListener(_changed);
      unawaited(_agent!.load());
    }
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.repo.removeListener(_changed);
    widget.plugins?.removeListener(_changed);
    widget.repo.watch(null);
    _highlightTimer?.cancel();
    _agent?.dispose();
    _composer.removeListener(_saveDraft);
    _composer.dispose();
    _focus.dispose();
    _scroll.dispose();
    _query.dispose();
    super.dispose();
  }

  void _saveDraft() {
    if (_ctx?.editing == true) return;
    if (_composer.text.trim().isEmpty) {
      _drafts.remove(widget.chatId);
    } else {
      _drafts[widget.chatId] = _composer.text;
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    if (p.pixels > p.maxScrollExtent - 300) unawaited(widget.repo.loadOlder(widget.chatId));
    final away = p.pixels > 400;
    if (away != _showJump) setState(() => _showJump = away);
  }

  /// The header is big only at the very start of the conversation, like the Decillion chats,
  /// and shrinks to a slim bar as the person comes back down to the latest messages.
  void _collapseTo(ScrollMetrics m) {
    if (m.axis != Axis.vertical) return;
    final next = ((m.maxScrollExtent - m.pixels) / 120).clamp(0.0, 1.0);
    if ((next - _collapse).abs() > 0.02 || (next != _collapse && (next == 0 || next == 1))) {
      setState(() => _collapse = next);
    }
  }

  bool _onScrollNote(ScrollNotification n) {
    if (n.depth == 0) _collapseTo(n.metrics);
    return false;
  }

  /// The list changed size (messages arrived, the window resized) without being scrolled.
  bool _onMetricsNote(ScrollMetricsNotification n) {
    if (n.depth == 0) _collapseTo(n.metrics);
    return false;
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    final msgs = widget.repo.messagesOf(widget.chatId);
    if (msgs.isNotEmpty && msgs.last.id != _lastSeen) {
      final newest = msgs.last;
      final first = _lastSeen.isEmpty;
      _lastSeen = newest.id;
      // A message that arrives while the chat is open is read.
      if (!first && !newest.sender.me) unawaited(widget.repo.markRead(widget.chatId));
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _errorText(Object e) => e is GatewayException ? e.message : '$e';

  Future<void> _openUrl(Uri u) async {
    try {
      if (widget.openUrl != null) {
        await widget.openUrl!(u);
      } else {
        await launchUrl(u, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      _snack(context.l10n.couldNotOpenThatLink);
    }
  }

  // ── sending ────────────────────────────────────────────────────────────────

  Future<void> _send() async {
    final text = _composer.text.trim();
    final chat = _chat;
    if (text.isEmpty || chat == null || _sending) return;
    final ctx = _ctx;
    setState(() => _sending = true);
    try {
      if (ctx?.editing == true && text == ctx!.message.body.trim()) {
        _clearContext();
        return;
      }
      await widget.repo.send(chat.id, text,
          replyTo: ctx != null && !ctx.editing ? ctx.message.id : '', editOf: ctx?.editing == true ? ctx!.message.id : '');
      _composer.clear();
      if (ctx?.editing == true) {
        _composer.text = _stash;
        _stash = '';
      }
      _drafts.remove(widget.chatId);
      if (mounted) setState(() => _ctx = null);
      _toBottom();
    } on GatewayException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _clearContext() {
    if (_ctx?.editing == true) {
      _composer.text = _stash;
      _stash = '';
    }
    setState(() => _ctx = null);
  }

  void _startReply(BridgedMessage m) {
    if (_ctx?.editing == true) _composer.text = _stash;
    setState(() => _ctx = ComposerContext.reply(m));
    _focus.requestFocus();
  }

  void _startEdit(BridgedMessage m) {
    if (_ctx?.editing != true) _stash = _composer.text;
    setState(() => _ctx = ComposerContext.edit(m));
    _composer.value = TextEditingValue(text: m.body, selection: TextSelection.collapsed(offset: m.body.length));
    _focus.requestFocus();
  }

  void _toBottom() {
    if (_scroll.hasClients) unawaited(_scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut));
  }

  Future<void> _attach() async {
    final chat = _chat;
    if (chat == null) return;
    final caps = chat.caps;
    final entries = await (widget.plugins?.composerEntries(chat) ?? Future.value(const <ComposerEntry>[]));
    if (!mounted) return;
    // The sheet has its own Poll tile wherever the chat takes polls, and the generic plugin offers
    // the same dialog: one tile for it, not two.
    final extra = [for (final e in entries) if (!(caps.poll && _isPollDialog(e.action))) e];
    final choice = await showAppSheet<String>(
      context,
      _AttachSheet(photos: caps.files, files: caps.files, poll: caps.poll, extra: extra, platformName: _platformName),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'media':
        await _sendFile(AttachmentKind.media);
      case 'file':
        await _sendFile(AttachmentKind.file);
      case 'poll':
        await _newPoll();
      default:
        final e = extra.where((x) => 'plugin:${x.id}' == choice).firstOrNull;
        if (e != null) await _run(e.action, null);
    }
  }

  Future<void> _sendFile(AttachmentKind kind) async {
    final chat = _chat;
    if (chat == null) return;
    final PickedAttachment? f;
    try {
      f = await (widget.pickFile ?? pickAttachment)(kind);
    } catch (e) {
      _snack(context.l10n.couldNotReadThatFile);
      return;
    }
    if (f == null || !mounted) return;
    final problem = attachmentProblem(f, chat.caps, _platformName);
    if (problem != null) {
      _snack(problem);
      return;
    }
    setState(() => _sending = true);
    try {
      var w = 0, h = 0;
      if (f.mime.startsWith('image/')) (w, h) = await _imageSize(f.bytes);
      final ctx = _ctx;
      await widget.repo.sendMedia(chat.id, f.bytes,
          name: f.name, mime: f.mime, replyTo: ctx != null && !ctx.editing ? ctx.message.id : '', width: w, height: h);
      if (mounted && ctx != null && !ctx.editing) setState(() => _ctx = null);
      _toBottom();
    } on GatewayException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  static Future<(int, int)> _imageSize(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final size = (frame.image.width, frame.image.height);
      frame.image.dispose();
      codec.dispose();
      return size;
    } catch (_) {
      return (0, 0);
    }
  }

  Future<void> _newPoll() async {
    final chat = _chat;
    if (chat == null) return;
    final draft = await showPollForm(context, chat.caps);
    if (draft == null || !mounted) return;
    try {
      await widget.repo.startPoll(chat.id, question: draft.question, answers: draft.answers, maxSelections: draft.multiple ? draft.answers.length : 1, hidden: draft.hidden);
      _toBottom();
    } on GatewayException catch (e) {
      _snack(e.message);
    }
  }

  // ── what a message can have done to it ────────────────────────────────────

  Future<void> _react(BridgedMessage m, String key) async {
    final chat = _chat;
    if (chat == null || !chat.caps.reaction) return;
    final mine = [for (final r in m.reactions) if (r.mine) r.key];
    try {
      if (mine.contains(key)) {
        await widget.repo.react(chat.id, m.id, key, on: false);
        return;
      }
      // A network that allows one reaction per message (WhatsApp) replaces it.
      final limit = chat.caps.reactionLimit;
      if (limit > 0) {
        for (var i = 0; i <= mine.length - limit; i++) {
          await widget.repo.react(chat.id, m.id, mine[i], on: false);
        }
      }
      await widget.repo.react(chat.id, m.id, key, on: true);
    } catch (e) {
      _snack(_errorText(e));
    }
  }

  Future<void> _delete(List<BridgedMessage> list) async {
    final chat = _chat;
    if (chat == null || list.isEmpty) return;
    final ok = await confirmAppAction(
      context,
      icon: Icons.delete_outline_rounded,
      title: list.length == 1 ? context.l10n.deleteThisMessage : context.l10n.deleteMessages(list.length),
      message: context.l10n.itIsRemovedForEveryoneIn2(_platformName),
      action: context.l10n.delete2,
      // One message is one tap to confirm; several ask for the tick.
      destructive: list.length > 1,
    );
    if (!ok || !mounted) return;
    for (final m in list) {
      try {
        await widget.repo.deleteMessage(chat.id, m.id);
      } catch (e) {
        _snack(_errorText(e));
        break;
      }
    }
  }

  String _textOf(BridgedMessage m) {
    if (m.poll != null) return '${m.poll!.question}\n${[for (final a in m.poll!.answers) '• ${a.text}'].join('\n')}';
    return m.body;
  }

  Future<void> _copy(List<BridgedMessage> list) async {
    final text = list.length == 1 ? _textOf(list.single) : list.map((m) => '${m.sender.me ? 'You' : m.sender.name}: ${_textOf(m)}').join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    _snack(context.l10n.copied);
  }

  Future<void> _actions(BridgedMessage m) async {
    final chat = _chat;
    if (chat == null) return;
    unawaited(HapticFeedback.selectionClick());
    final choice = await showMessageActions(context, message: m, chat: chat, canAskAgent: _agent != null);
    if (choice == null || !mounted) return;
    switch (choice.kind) {
      case MessageActionKind.react:
        await _react(m, choice.emoji);
      case MessageActionKind.reply:
        _startReply(m);
      case MessageActionKind.copy:
        await _copy([m]);
      case MessageActionKind.edit:
        _startEdit(m);
      case MessageActionKind.delete:
        await _delete([m]);
      case MessageActionKind.select:
        setState(() => _selected.add(m.id));
      case MessageActionKind.askAgent:
        await _ask(only: {m.id});
      case MessageActionKind.details:
        await showMessageDetails(context, m, _platformName);
    }
  }

  void _toggle(BridgedMessage m) => setState(() => _selected.contains(m.id) ? _selected.remove(m.id) : _selected.add(m.id));

  List<BridgedMessage> get _selectedMessages => [for (final m in widget.repo.messagesOf(widget.chatId)) if (_selected.contains(m.id)) m];

  // ── what a plugin asked for ───────────────────────────────────────────────

  Future<void> _onPlugin(BridgedMessage m, String handler, Map<String, dynamic> data) async {
    final chat = _chat;
    final host = widget.plugins;
    if (chat == null || host == null) return;
    final actions = await host.act(handler, data, m, chat);
    for (final a in actions) {
      if (!mounted) return;
      await _run(a, m);
    }
  }

  Future<void> _run(PluginAction a, BridgedMessage? m) async {
    final chat = _chat;
    if (chat == null) return;
    try {
      switch (a) {
        case PluginVote(:final poll, :final answers):
          await widget.repo.vote(chat.id, poll, answers);
        case PluginOpenUrl(:final url):
          await _openUrl(url);
        case PluginCopy(:final text, :final toast):
          await Clipboard.setData(ClipboardData(text: text));
          _snack(toast.isEmpty ? context.l10n.copied : toast);
        case PluginDialog():
          if (chat.caps.poll) await _newPoll();
        case PluginReact(:final message, :final key):
          final target = widget.repo.messagesOf(chat.id).where((x) => x.id == message).firstOrNull ?? m;
          if (target != null) await _react(target, key);
      }
    } catch (e) {
      _snack(_errorText(e));
    }
  }

  void _prefetch(List<BridgedMessage> msgs, BridgedChat chat) {
    final host = widget.plugins;
    if (host == null || _prefetching) return;
    final todo = [for (final m in msgs.reversed) if (!host.known(m, chat)) m].take(60).toList();
    if (todo.isEmpty) return;
    _prefetching = true;
    unawaited(host.prefetch(todo, chat).catchError((Object _) {}).whenComplete(() {
      _prefetching = false;
      if (mounted) setState(() {});
    }));
  }

  // ── agents ─────────────────────────────────────────────────────────────────

  Future<void> _ask({Set<String>? only, String? initial}) async {
    final chat = _chat;
    final agent = _agent;
    if (chat == null || agent == null) return;
    if (!chat.agentAccess) {
      final ok = await showAgentConsent(context, platformName: _platformName, chatTitle: chat.title);
      if (!ok || !mounted) return;
      try {
        await widget.repo.setAgentAccess(chat.id, true);
      } on GatewayException catch (e) {
        _snack(e.message);
        return;
      }
    }
    if (!mounted) return;
    final choice = await showAskAgentSheet(context, platformName: _platformName, agents: agent.choices, initial: initial, selectedCount: only?.length);
    if (choice == null) return;
    final messages = widget.repo.messagesOf(chat.id);
    final context0 = agentContextFor(chat, _platformName, messages, only: choice.onlySelected ? only : null);
    final n = (context0['messages'] as List).length;
    await agent.ask(choice.instruction, context0, agent: choice.agent, computer: choice.computer, about: choice.onlySelected ? '$n selected' : context.l10n.theLatestMessages(n));
    if (agent.error != null && mounted) _snack(agent.error!);
    if (_selecting && mounted) setState(_selected.clear);
  }

  /// A card of an agent's reply answered, or an answer it offered tapped: the agent is asked
  /// again, in the same thread, what was shown to it before. The answer goes to the agent only.
  Future<void> _followUp(AgentExchange from, String text) async {
    final chat = _chat;
    final agent = _agent;
    if (chat == null || agent == null || text.trim().isEmpty) return;
    if (!chat.agentAccess) {
      _snack(context.l10n.yourAgentsCanNoLongerRead);
      return;
    }
    final shown = agentContextFor(chat, _platformName, widget.repo.messagesOf(chat.id));
    await agent.ask(text.trim(), shown, agent: from.agentId, computer: from.computer, about: context.l10n.yourAnswer2);
    if (agent.error != null && mounted) _snack(agent.error!);
  }

  /// What the agents put on this chat's desk (a page they built, an Elpian report, the computer), kept by the
  /// node in the thread's room. It is the person's own room: nothing on it is sent to the chat.
  Future<void> _openDesk(BridgedChat chat) async {
    final agent = _agent;
    final build = widget.deskBuilder;
    if (agent == null || build == null || !agent.hasDesk) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (ctx) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.agentDesk(chat.title)), bottom: PreferredSize(preferredSize: const Size.fromHeight(24), child: Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(onlyYouNotice(_platformName), style: Theme.of(ctx).textTheme.labelSmall)))),
        body: build(ctx, agent.spaceId, agent.roomId, chat.title),
      ),
    ));
  }

  Future<void> _revoke() async {
    final chat = _chat;
    if (chat == null) return;
    await widget.repo.setAgentAccess(chat.id, false);
    if (mounted) _snack(context.l10n.yourAgentsCanNoLongerRead);
  }

  Future<void> _sendAsMe(String text) async {
    final chat = _chat;
    if (chat == null) return;
    try {
      await widget.repo.send(chat.id, text);
    } on GatewayException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _openGroup(BridgedChat chat) async {
    final platform = widget.repo.platforms.where((p) => p.id == chat.platform).firstOrNull;
    final r = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => GroupInfoPage(repo: widget.repo, api: widget.api, chatId: chat.id, platform: platform),
    ));
    // The person left the group: the chat is gone, so leave it too.
    if (r == leftGroup && mounted) Navigator.of(context).pop();
  }

  // ── search ─────────────────────────────────────────────────────────────────

  void _search(String q) {
    final hits = searchMessages(widget.repo.messagesOf(widget.chatId), q);
    setState(() {
      _hits = hits;
      _hit = 0;
    });
    if (hits.isNotEmpty) unawaited(_jumpTo(hits.first.id));
  }

  void _step(int by) {
    if (_hits.isEmpty) return;
    setState(() => _hit = (_hit + by + _hits.length) % _hits.length);
    unawaited(_jumpTo(_hits[_hit].id));
  }

  /// Scrolls to a message and lights it up for a moment. The list builds only what is on
  /// screen, so it first goes near the message, then lets the message place itself.
  Future<void> _jumpTo(String id) async {
    if (!_scroll.hasClients) return;
    setState(() => _highlight = id);
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _highlight = null);
    });
    final chat = _chat;
    if (chat == null) return;
    final entries = _entries(chat).reversed.toList();
    final at = entries.indexWhere((e) => e is MessageEntry && e.message.id == id);
    if (at < 0) return;
    for (var i = 0; i < 8; i++) {
      final ctx = _keys[id]?.currentContext;
      if (ctx != null) {
        await Scrollable.ensureVisible(ctx, alignment: .5, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        return;
      }
      if (!_scroll.hasClients) return;
      _scroll.jumpTo((at * 84.0).clamp(0.0, _scroll.position.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  List<TimelineEntry> _entries(BridgedChat chat) => buildTimeline(widget.repo.messagesOf(chat.id), exchanges: _agent?.exchanges ?? const [], unread: _unreadAtOpen);

  // ── drawing ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final chat = _chat;
    if (chat == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(context.l10n.thisChatIsNotAvailable)));
    }
    final msgs = widget.repo.messagesOf(chat.id);
    _prefetch(msgs, chat);
    final entries = _entries(chat);
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_selecting && !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() {
          _selected.clear();
          _searching = false;
          _hits = const [];
          _query.clear();
        });
      },
      child: Scaffold(
        body: LayoutBuilder(builder: (context, box) {
          // The bar floats over the messages, so they scroll under its glass.
          final tight = box.maxWidth < 420;
          final topPad = MediaQuery.paddingOf(context).top;
          final expanded = tight ? _expandedTight : _expandedWide;
          final barHeight = _busyBar ? _collapsedBar : expanded + (_collapsedBar - expanded) * _collapse;
          return Stack(children: [
            Positioned.fill(
              child: Column(children: [
                Expanded(
                  child: Stack(children: [
                    NotificationListener<ScrollMetricsNotification>(onNotification: _onMetricsNote, child: NotificationListener<ScrollNotification>(onNotification: _onScrollNote, child: _list(chat, entries, scheme, topInset: topPad + expanded))),
                    Positioned(
                      right: AppSpacing.md,
                      bottom: AppSpacing.md,
                      child: AnimatedScale(
                        scale: _showJump ? 1 : 0,
                        duration: const Duration(milliseconds: 160),
                        child: FloatingActionButton.small(key: const ValueKey('jump-bottom'), tooltip: context.l10n.latestMessages, onPressed: _toBottom, child: const Icon(Icons.keyboard_arrow_down_rounded)),
                      ),
                    ),
                  ]),
                ),
                if (chat.request) _Notice(icon: Icons.mark_email_unread_outlined, text: context.l10n.thisIsAMessageRequestNothing),
                if (chat.blocked) _Notice(icon: Icons.block_rounded, text: context.l10n.youBlockedThisChat),
                if (_searching) _searchBar(scheme) else if (!chat.blocked) _composerBar(chat),
              ]),
            ),
            Positioned(top: topPad, left: 0, right: 0, child: _bar(chat, barHeight, tight)),
          ]);
        }),
      ),
    );
  }

  static const _expandedWide = 132.0;
  static const _expandedTight = 64.0;
  static const _collapsedBar = 56.0;

  /// Selecting or searching swaps the header for a plain bar of the same pill shape.
  bool get _busyBar => _selecting || _searching;

  /// The floating bar over the chat: the collapsing header, or, while selecting or searching,
  /// a bar of the same pill shape with what that mode needs.
  Widget _bar(BridgedChat chat, double height, bool tight) {
    final scheme = Theme.of(context).colorScheme;
    if (_selecting) {
      final picked = _selectedMessages;
      final canDelete = picked.isNotEmpty && picked.every((m) => canDeleteNow(m, chat.caps));
      return FloatingChatPill(
        height: height,
        child: Row(children: [
          IconButton(tooltip: context.l10n.clearSelection, icon: const Icon(Icons.close_rounded), onPressed: () => setState(_selected.clear)),
          Expanded(child: Text('${_selected.length} selected', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -.2))),
          IconButton(key: const ValueKey('select-copy'), tooltip: context.l10n.copy, icon: const Icon(Icons.copy_rounded), onPressed: () async {
            await _copy(picked);
            if (mounted) setState(_selected.clear);
          }),
          if (_agent != null) IconButton(key: const ValueKey('select-ask'), tooltip: context.l10n.askAnAgentAboutThese, icon: const Icon(Icons.auto_awesome_rounded), onPressed: () => unawaited(_ask(only: {..._selected}))),
          if (canDelete) IconButton(key: const ValueKey('select-delete'), tooltip: context.l10n.delete2, icon: Icon(Icons.delete_outline_rounded, color: scheme.error), onPressed: () async {
            await _delete(picked);
            if (mounted) setState(_selected.clear);
          }),
        ]),
      );
    }
    if (_searching) {
      return FloatingChatPill(
        height: height,
        child: Row(children: [
          IconButton(tooltip: context.l10n.closeSearch, icon: const Icon(Icons.arrow_back_rounded), onPressed: () => setState(() {
                _searching = false;
                _hits = const [];
                _query.clear();
              })),
          Expanded(child: TextField(key: const ValueKey('search-field'), controller: _query, autofocus: true, onChanged: _search, textInputAction: TextInputAction.search, decoration: InputDecoration(hintText: context.l10n.searchThisChat, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false))),
        ]),
      );
    }
    final typing = widget.repo.typingIn(chat.id);
    final subtitle = typing.isNotEmpty
        ? context.l10n.typing(typing.join(', '), typing.length == 1 ? 'is' : 'are')
        : (chat.kind != 'dm' && chat.members > 0 ? '${chat.members} members · $_platformName' : _platformName);
    final api = widget.api;
    final summary = summaryOfBridged(chat, imageUrl: api.mediaUrlNow(chat.avatar) ?? '');
    final canBack = !widget.embedded && (ModalRoute.of(context)?.canPop ?? false);
    return FloatingChatHeader(
      height: height,
      collapse: _collapse,
      title: chat.title,
      subtitle: subtitle,
      subtitleKey: const ValueKey('chat-subtitle'),
      subtitleColor: typing.isNotEmpty ? scheme.primary : null,
      subtitleWhenTight: true,
      pinSubtitle: typing.isNotEmpty,
      titleKey: const ValueKey('chat-title'),
      // A group's name opens the group: who is in it, and what can be changed.
      onTap: chat.kind == 'dm' ? null : () => unawaited(_openGroup(chat)),
      avatarBuilder: (size) => ChatAvatar(chat: summary, radius: size / 2),
      leading: canBack ? IconButton(tooltip: context.l10n.back, icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.of(context).maybePop()) : null,
      actions: [
        IconButton(key: const ValueKey('search'), tooltip: context.l10n.search2, icon: const Icon(Icons.search_rounded), onPressed: () => setState(() => _searching = true)),
        if (_agent != null)
          PopupMenuButton<String>(
            tooltip: context.l10n.agents,
            icon: Icon(chat.agentAccess ? Icons.auto_awesome_rounded : Icons.auto_awesome_outlined),
            onSelected: (v) {
              if (v == 'revoke') unawaited(_revoke());
              if (v == 'clear') unawaited(_agent!.clear());
              if (v == 'desk') unawaited(_openDesk(chat));
            },
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(chat.agentAccess ? context.l10n.yourAgentsMayReadThisChat : context.l10n.agentsHaveNoAccessToThis)),
              if (widget.deskBuilder != null && (_agent?.hasDesk ?? false)) PopupMenuItem(value: 'desk', child: Text(context.l10n.agentDesk2)),
              if (chat.agentAccess) PopupMenuItem(value: 'revoke', child: Text(context.l10n.stopAgentsReadingThisChat)),
              if (_agent?.exchanges.isNotEmpty ?? false) PopupMenuItem(value: 'clear', child: Text(context.l10n.clearWhatIAskedAgentsHere)),
            ],
          ),
      ],
    );
  }

  Widget _list(BridgedChat chat, List<TimelineEntry> entries, ColorScheme scheme, {required double topInset}) {
    if (entries.isEmpty) {
      final err = widget.repo.error;
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl + topInset, AppSpacing.xl, AppSpacing.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(err == null ? Icons.chat_bubble_outline_rounded : Icons.cloud_off_rounded, size: 44, color: scheme.outline),
            const SizedBox(height: AppSpacing.sm),
            Text(err ?? context.l10n.noMessagesYet, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            if (err == null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(context.l10n.sayHelloOn(_platformName), style: TextStyle(color: scheme.onSurfaceVariant))),
            if (err != null) TextButton(onPressed: () => unawaited(widget.repo.openChat(chat.id)), child: Text(context.l10n.tryAgain)),
          ]),
        ),
      );
    }
    final reversed = entries.reversed.toList();
    final older = widget.repo.hasOlder(chat.id);
    return ListView.builder(
      key: const ValueKey('timeline'),
      controller: _scroll,
      reverse: true,
      padding: EdgeInsets.only(top: topInset + AppSpacing.xs, bottom: AppSpacing.xs),
      itemCount: reversed.length + (older ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == reversed.length) {
          return const Padding(padding: EdgeInsets.all(AppSpacing.md), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))));
        }
        final e = reversed[i];
        switch (e) {
          case DayEntry():
            return _DayChip(label: dayLabel(e.day));
          case UnreadEntry():
            return _UnreadDivider(count: e.count);
          case AgentEntry():
            return AgentExchangeCard(
              exchange: e.exchange,
              platformName: _platformName,
              onCancel: () => unawaited(_agent!.cancel(e.exchange)),
              onAnswer: (a) => unawaited(_agent!.answer(e.exchange, a)),
              onUseAsDraft: (t) => setState(() => _composer.text = t),
              onSendAsMe: _sendAsMe,
              host: widget.richHost.inThread(_agent!.spaceId, _agent!.roomId),
              latest: _agent!.exchanges.isNotEmpty && _agent!.exchanges.last.runId == e.exchange.runId,
              onFollowUp: (t) => unawaited(_followUp(e.exchange, t)),
            );
          case MessageEntry():
            final m = e.message;
            return KeyedSubtree(
              key: _keys.putIfAbsent(m.id, () => GlobalKey(debugLabel: 'msg-${m.id}')),
              child: BridgedBubble(
                key: ValueKey('msg-${m.id}'),
                entry: e,
                chat: chat,
                api: widget.api,
                slots: widget.plugins?.peek(m, chat),
                selected: _selected.contains(m.id),
                selecting: _selecting,
                highlighted: _highlight == m.id,
                onTap: _selecting ? () => _toggle(m) : null,
                onLongPress: _selecting ? () => _toggle(m) : () => unawaited(_actions(m)),
                onReply: () => _startReply(m),
                onReact: (k) => unawaited(_react(m, k)),
                onOpenQuote: (t) => unawaited(_jumpTo(t.id)),
                onOpenLink: (u) => unawaited(_openUrl(u)),
                onPluginEvent: (h, d) => unawaited(_onPlugin(m, h, d)),
                onWho: (r) => unawaited(showReactionPeople(context, r)),
              ),
            );
        }
      },
    );
  }

  Widget _searchBar(ColorScheme scheme) {
    final shell = ThemeChrome.inputShell(context, elevated: true);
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
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(children: [
              Expanded(child: Text(_query.text.trim().isEmpty ? context.l10n.typeToSearch : (_hits.isEmpty ? 'No matches in the loaded messages' : '${_hit + 1} of ${_hits.length}'), key: const ValueKey('search-count'), style: TextStyle(color: scheme.onSurfaceVariant))),
              IconButton(tooltip: context.l10n.olderMatch, icon: const Icon(Icons.keyboard_arrow_up_rounded), onPressed: _hits.length > 1 ? () => _step(1) : null),
              IconButton(tooltip: context.l10n.newerMatch, icon: const Icon(Icons.keyboard_arrow_down_rounded), onPressed: _hits.length > 1 ? () => _step(-1) : null),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _composerBar(BridgedChat chat) => ChatComposer(
        controller: _composer,
        focus: _focus,
        chat: chat,
        platformName: _platformName,
        sending: _sending,
        onSend: _send,
        onAttach: _attach,
        replyContext: _ctx,
        onClearContext: _clearContext,
        onAsk: _agent == null ? null : _ask,
        canAttach: chat.caps.files || chat.caps.poll || widget.plugins != null,
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: s.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: Row(children: [
        Icon(icon, size: 18, color: s.onSecondaryContainer),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: TextStyle(color: s.onSecondaryContainer, fontSize: 13))),
      ]),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: s.surfaceContainerHighest.withValues(alpha: .8), borderRadius: BorderRadius.circular(999)),
          child: Text(label, style: TextStyle(color: s.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

class _UnreadDivider extends StatelessWidget {
  const _UnreadDivider({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('unread-divider'),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs, horizontal: AppSpacing.md),
      child: Row(children: [
        Expanded(child: Divider(color: s.primary.withValues(alpha: .5))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm), child: Text(count == 1 ? context.l10n.n1UnreadMessage : context.l10n.unreadMessages(count), style: TextStyle(color: s.primary, fontSize: 12, fontWeight: FontWeight.w700))),
        Expanded(child: Divider(color: s.primary.withValues(alpha: .5))),
      ]),
    );
  }
}

bool _isPollDialog(PluginAction a) => a is PluginDialog && a.kind == 'poll';

class _AttachSheet extends StatelessWidget {
  const _AttachSheet({required this.photos, required this.files, required this.poll, required this.extra, required this.platformName});
  final bool photos, files, poll;
  final List<ComposerEntry> extra;
  final String platformName;

  static IconData _icon(String name) => switch (name) {
        'poll' => Icons.poll_rounded,
        'location' => Icons.place_rounded,
        'link' => Icons.link_rounded,
        'star' => Icons.star_rounded,
        'bolt' => Icons.bolt_rounded,
        'gift' => Icons.card_giftcard_rounded,
        _ => Icons.extension_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final tiles = <(String, IconData, String)>[
      if (photos) ('media', Icons.photo_library_rounded, appL10n.data('Photo or video')),
      if (files) ('file', Icons.insert_drive_file_rounded, appL10n.data('File')),
      if (poll) ('poll', Icons.poll_rounded, appL10n.data('Poll')),
      for (final e in extra) ('plugin:${e.id}', _icon(e.icon), e.label),
    ];
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.md),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.l10n.sendTo(platformName), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: AppSpacing.sm),
          if (tiles.isEmpty) Text(context.l10n.thisChatTakesTextOnly, style: TextStyle(color: scheme.onSurfaceVariant)),
          Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
            for (final t in tiles)
              SizedBox(
                width: 96,
                child: InkWell(
                  key: ValueKey('attach-${t.$1}'),
                  borderRadius: BorderRadius.circular(AppSpacing.sm),
                  onTap: () => Navigator.pop(context, t.$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Column(children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(18)),
                        child: Icon(t.$2, color: scheme.onPrimaryContainer),
                      ),
                      const SizedBox(height: 6),
                      Text(t.$3, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12.5)),
                    ]),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}
