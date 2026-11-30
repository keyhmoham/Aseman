import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/messenger_gateway.dart';
import '../../data/models/messenger.dart';
import 'platform_traits.dart';

/// Connects an account of [platform]: the gateway hands over the bridge's own
/// login, one step at a time, and this draws each step. It never knows what a
/// network's login is like; it knows the few kinds of step there are (a form,
/// something to scan and wait on, a web page, done). Returns true once an
/// account was connected.
Future<bool> showLoginFlow(BuildContext context, MessengerApi api, MessengerPlatform platform) async {
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: LoginFlowSheet(api: api, platform: platform),
    ),
  );
  return done ?? false;
}

class LoginFlowSheet extends StatefulWidget {
  const LoginFlowSheet({super.key, required this.api, required this.platform});
  final MessengerApi api;
  final MessengerPlatform platform;

  @override
  State<LoginFlowSheet> createState() => _LoginFlowSheetState();
}

class _LoginFlowSheetState extends State<LoginFlowSheet> {
  LoginStep? _step;
  GatewayException? _error;
  bool _busy = false;
  int _generation = 0; // a step the person has left must not draw itself later
  bool _cancelSent = false;
  String? _inputProblem;
  final _form = GlobalKey<FormState>();
  final Map<String, TextEditingController> _text = {};
  final Map<String, String> _choice = {};

  @override
  void initState() {
    super.initState();
    if (widget.platform.flows.length == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _start(widget.platform.flows.first));
    }
  }

  @override
  void dispose() {
    _generation++;
    for (final c in _text.values) {
      c.dispose();
    }
    _cancelLogin();
    super.dispose();
  }

  Future<void> _start(LoginFlow flow) async {
    await _run(() => widget.api.startLogin(widget.platform.id, flow.id));
  }

  Future<void> _run(Future<LoginStep> Function() call) async {
    final g = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _inputProblem = null;
    });
    try {
      final step = await call();
      if (!mounted || g != _generation) return;
      _enter(step);
    } on GatewayException catch (e) {
      if (!mounted || g != _generation) return;
      if (e.code == 'bad_input' && _step != null) {
        // Nothing reached the network: the person fixes what they pasted and sends it again.
        setState(() {
          _busy = false;
          _inputProblem = e.message;
        });
        return;
      }
      setState(() {
        _busy = false;
        _error = e;
        // A failed step ends the login (the gateway forgets it): start again from the beginning.
        _step = null;
      });
    }
  }

  void _enter(LoginStep step) {
    for (final c in _text.values) {
      c.dispose();
    }
    _text.clear();
    _choice.clear();
    for (final f in step.fields) {
      if (f.type == 'select') {
        _choice[f.id] = f.defaultValue.isNotEmpty ? f.defaultValue : (f.options.isEmpty ? '' : f.options.first.id);
      } else {
        _text[f.id] = TextEditingController(text: f.defaultValue);
      }
    }
    setState(() {
      _step = step;
      _busy = false;
    });
    if (step.done) {
      Navigator.of(context).maybePop(true);
    } else if (step.type == 'display_and_wait') {
      // Nothing to type: ask the bridge to say when it is over (it holds the call).
      unawaited(_run(() => widget.api.loginStep(step.processId, step.stepId, 'display_and_wait', const {})));
    }
  }

  Future<void> _submitForm() async {
    final step = _step;
    if (step == null || !(_form.currentState?.validate() ?? false)) return;
    final data = <String, dynamic>{
      for (final e in _text.entries) if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
      ..._choice,
    };
    await _run(() => widget.api.loginStep(step.processId, step.stepId, 'user_input', data));
  }

  /// Tells the gateway to drop an unfinished login, once, however the sheet is left.
  void _cancelLogin() {
    final s = _step;
    if (_cancelSent || s == null || s.done) return;
    _cancelSent = true;
    unawaited(widget.api.cancelLogin(s.processId).catchError((Object _) {}));
  }

  void _cancel() {
    _generation++;
    _cancelLogin();
    Navigator.of(context).maybePop(false);
  }

  @override
  Widget build(BuildContext context) {
    final traits = PlatformTraits.of(widget.platform.id);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              PlatformBadge(platform: widget.platform.id),
              const SizedBox(width: 12),
              Expanded(child: Text('Connect ${widget.platform.name}', style: Theme.of(context).textTheme.titleLarge)),
              IconButton(tooltip: 'Cancel', onPressed: _cancel, icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 8),
            if (_error != null) _errorCard(context),
            if (_step == null && _error == null && widget.platform.flows.length > 1) _flowPicker(context),
            if (_step == null && _busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            if (_step != null) ..._stepBody(context, _step!, traits),
          ],
        ),
      ),
    );
  }

  Widget _flowPicker(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(PlatformTraits.of(widget.platform.id).connectHint, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        Text('How do you want to connect?', style: Theme.of(context).textTheme.titleSmall),
        for (final f in widget.platform.flows)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(f.name.isEmpty ? f.id : f.name),
            subtitle: f.description.isEmpty ? null : Text(f.description),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _busy ? null : () => _start(f),
          ),
      ]);

  Widget _errorCard(BuildContext context) {
    final e = _error!;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.message, style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600)),
          if (e.source == 'bridge' && e.code.isNotEmpty) Text(e.code, style: TextStyle(color: scheme.onErrorContainer.withValues(alpha: .7), fontSize: 11)),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: () => setState(() {
              _error = null;
              if (widget.platform.flows.length == 1) _start(widget.platform.flows.first);
            }),
            child: const Text('Try again'),
          ),
        ]),
      ),
    );
  }

  List<Widget> _stepBody(BuildContext context, LoginStep step, PlatformTraits traits) {
    final text = Theme.of(context).textTheme;
    final intro = [
      if (step.instructions.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(step.instructions, style: text.bodyMedium)),
    ];
    switch (step.type) {
      case 'user_input':
        return [
          ...intro,
          Form(
            key: _form,
            child: Column(children: [
              for (final f in step.fields) Padding(padding: const EdgeInsets.only(bottom: 12), child: _field(f)),
            ]),
          ),
          FilledButton(onPressed: _busy ? null : _submitForm, child: _busy ? const _Spinner() : const Text('Continue')),
        ];
      case 'display_and_wait':
        final d = step.display;
        return [
          ...intro,
          if (traits.connectHint.isNotEmpty && d?.kind == 'qr') Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(traits.connectHint, style: text.bodyMedium)),
          if (d != null && d.kind == 'qr') Center(child: QrView(data: d.data)),
          if (d != null && d.kind == 'emoji') Center(child: Text(d.data, style: const TextStyle(fontSize: 56))),
          if (d != null && d.kind == 'code') Center(child: SelectableText(d.data, style: text.headlineMedium?.copyWith(fontFamily: 'monospace', letterSpacing: 4))),
          const SizedBox(height: 16),
          const Center(child: _Waiting()),
        ];
      case 'complete':
        return [const Center(child: Padding(padding: EdgeInsets.all(16), child: Icon(Icons.check_circle_rounded, size: 48, color: Colors.green)))];
      case 'cookies':
        return [
          ...intro,
          _CookiesStep(
            key: ValueKey('cookies-${step.stepId}'),
            platformName: widget.platform.name,
            cookies: step.cookies,
            problem: _inputProblem,
            busy: _busy,
            onSubmit: (pasted) => _run(() => widget.api.loginStep(step.processId, step.stepId, 'cookies', const {}, paste: pasted)),
          ),
        ];
      default:
        return [...intro, _Unsupported('This kind of sign-in step (${step.type}) is not supported in this version of the app.')];
    }
  }

  Widget _field(LoginField f) {
    final label = f.name.isEmpty ? f.id : f.name;
    if (f.type == 'select') {
      return DropdownButtonFormField<String>(
        initialValue: _choice[f.id],
        decoration: InputDecoration(labelText: label, helperText: f.description.isEmpty ? null : f.description),
        items: [for (final o in f.options) DropdownMenuItem(value: o.id, child: Text(o.name.isEmpty ? o.id : o.name))],
        onChanged: (v) => setState(() => _choice[f.id] = v ?? ''),
      );
    }
    final keyboard = switch (f.type) {
      'phone_number' => TextInputType.phone,
      'email' => TextInputType.emailAddress,
      '2fa_code' => TextInputType.number,
      'url' || 'domain' => TextInputType.url,
      _ => TextInputType.text,
    };
    return TextFormField(
      controller: _text[f.id],
      keyboardType: keyboard,
      obscureText: f.secret,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: label,
        helperText: f.description.isEmpty ? null : f.description,
        hintText: f.placeholder.isEmpty ? null : f.placeholder,
      ),
      validator: (v) {
        final value = (v ?? '').trim();
        if (value.isEmpty) return f.optional ? null : 'Required';
        if (f.pattern.isNotEmpty) {
          try {
            if (!RegExp(f.pattern).hasMatch(value)) return 'Not in the expected format';
          } catch (_) {
            // A pattern Dart cannot read is the bridge's to enforce.
          }
        }
        return null;
      },
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) => const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2));
}

class _Waiting extends StatelessWidget {
  const _Waiting();
  @override
  Widget build(BuildContext context) => const Row(mainAxisSize: MainAxisSize.min, children: [
        _Spinner(),
        SizedBox(width: 10),
        Text('Waiting for you…'),
      ]);
}

class _Unsupported extends StatelessWidget {
  const _Unsupported(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        const Icon(Icons.info_outline_rounded),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ])));
}


/// A network that signs in on its own web page. A web page cannot read another
/// site's cookies, so the person signs in on that site and pastes what the
/// browser shows for the request (the same thing mautrix's own login accepts).
class _CookiesStep extends StatefulWidget {
  const _CookiesStep({super.key, required this.platformName, required this.cookies, required this.problem, required this.busy, required this.onSubmit});
  final String platformName;
  final LoginCookies? cookies;
  final String? problem;
  final bool busy;
  final void Function(String pasted) onSubmit;

  @override
  State<_CookiesStep> createState() => _CookiesStepState();
}

class _CookiesStepState extends State<_CookiesStep> {
  final _paste = TextEditingController();

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('The address was copied: open it in a private window.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cookies;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (c == null) return const _Unsupported('This sign-in step did not say what it needs. Try again later.');
    final needed = [for (final f in c.fields) if (f.required) f.id];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${widget.platformName} signs in on its own web page, and a web page cannot read another site\'s cookies. So do this on a computer, then paste the result here:', style: text.bodyMedium),
      const SizedBox(height: 10),
      _num('1', 'Open this page in a private (incognito) window and sign in.'),
      Row(children: [
        FilledButton.tonalIcon(
          key: const ValueKey('open-signin-page'),
          onPressed: () => _open(c.url),
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: const Text('Open the sign-in page'),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Copy the address',
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: c.url));
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Address copied.')));
          },
          icon: const Icon(Icons.copy_rounded),
        ),
      ]),
      const SizedBox(height: 8),
      _num('2', 'Open the browser\'s developer tools (F12), go to Network and reload the page. Right-click the request for the page you signed in to, then Copy → Copy as cURL (bash).'),
      _num('3', 'Paste it below. A JSON object with ${needed.isEmpty ? 'the values' : needed.join(', ')} works too.'),
      if (c.jsRequired)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('This network also needs a script to run on its page, which pasting cannot do: it may not work from here.', style: TextStyle(color: scheme.error)),
        ),
      const SizedBox(height: 10),
      TextField(
        key: const ValueKey('cookie-paste'),
        controller: _paste,
        minLines: 3,
        maxLines: 6,
        autocorrect: false,
        enableSuggestions: false,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          hintText: "curl 'https://…' -H 'cookie: …'",
          errorText: widget.problem,
          errorMaxLines: 4,
        ),
      ),
      const SizedBox(height: 6),
      Text('What you paste is sent to your own server only, to sign you in. It is not stored by this app.', style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 10),
      FilledButton(
        key: const ValueKey('cookie-submit'),
        onPressed: widget.busy ? null : () => widget.onSubmit(_paste.text),
        child: widget.busy ? const _Spinner() : const Text('Continue'),
      ),
    ]);
  }

  Widget _num(String n, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 10, child: Text(n, style: const TextStyle(fontSize: 11))),
          const SizedBox(width: 8),
          Expanded(child: Text(t)),
        ]),
      );
}
