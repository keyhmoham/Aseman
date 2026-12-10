import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_dependencies.dart';
import '../../../core/auth/federated_sign_in.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/network/session_controller.dart';
import '../../../core/platform/platform_mode.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_shape.dart';
import '../../../core/theme/session_theme_sync.dart';
import '../../../core/theme/theme_pack_controller.dart';
import '../../../data/services/buddy_service.dart' show AuthConfig;
import '../../../shared/widgets/app_brand.dart';
import '../../../shared/widgets/overlay_panels.dart';
import '../../../shared/widgets/segmented_tab_bar.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/sky_ui.dart';
import '../../brain/brain_avatar.dart';
import '../../marketing/marketing_links.dart';
import 'google_sign_in_button.dart';
import 'sso_sign_in.dart';

/// Gates the whole app behind authentication. Shows the auth screen until a
/// session exists, then the main shell.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.dependencies, required this.child});

  final AppDependencies dependencies;
  final Widget child;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _themeSyncedFor;

  @override
  void initState() {
    super.initState();
    widget.dependencies.sessionController.addListener(_syncViewer);
    _syncViewer();
  }

  @override
  void didUpdateWidget(covariant AuthGate old) {
    super.didUpdateWidget(old);
    if (old.dependencies.sessionController !=
        widget.dependencies.sessionController) {
      old.dependencies.sessionController.removeListener(_syncViewer);
      widget.dependencies.sessionController.addListener(_syncViewer);
      _syncViewer();
    }
  }

  @override
  void dispose() {
    widget.dependencies.sessionController.removeListener(_syncViewer);
    super.dispose();
  }

  void _syncViewer() {
    final session = widget.dependencies.sessionController;
    if (!session.isReady) return;
    if (!session.isLoggedIn) {
      BrainAvatarPrefs.viewerId = '';
      BrainAvatarPrefs.clearLive();
      _themeSyncedFor = null;
      return;
    }
    final accountId = session.session?.accountId ?? '';
    if (BrainAvatarPrefs.viewerId != accountId) {
      BrainAvatarPrefs.viewerId = accountId;
    }
    if (_themeSyncedFor != accountId) {
      _themeSyncedFor = accountId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_pullActiveTheme());
      });
    }
  }

  Future<void> _pullActiveTheme() async {
    if (!mounted) return;
    // Read scopes without registering an InheritedWidget dependency from
    // this async path (dependOnInheritedWidget outside build races rebuilds).
    final settings = context
        .getInheritedWidgetOfExactType<AppSettingsScope>()
        ?.notifier;
    final packs =
        context.getInheritedWidgetOfExactType<ThemePackScope>()?.notifier;
    if (settings == null || packs == null) {
      // Scopes not ready yet — allow a retry on the next session notify.
      _themeSyncedFor = null;
      return;
    }
    final sync = SessionThemeSync(
      service: widget.dependencies.service,
      settings: settings,
      packs: packs,
    );
    await sync.syncFromServer();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.dependencies.sessionController,
      builder: (context, _) {
        if (!widget.dependencies.sessionController.isReady) {
          return const Scaffold(body: SafeArea(child: SkeletonPage()));
        }
        if (!widget.dependencies.sessionController.isLoggedIn) {
          return AuthScreen(dependencies: widget.dependencies);
        }
        return widget.child;
      },
    );
  }
}

/// Login / register screen against the Buddy auth namespace.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tabs;
  final handleController = TextEditingController();
  final emailController = TextEditingController();
  final accountController = TextEditingController();
  final passwordController = TextEditingController();
  final inviteController = TextEditingController();
  bool _obscure = true;

  /// How the node takes new people (`auth.config`): open, by invite code or
  /// closed, and whether a new account verifies its email before signing in.
  AuthConfig _config = const AuthConfig();

  bool get _creating => tabs.index == 1 && !_config.signupClosed;

  /// The invite code a sign-up (or a first Google / Apple sign-in) carries.
  String get _inviteCode =>
      _creating && _config.inviteOnly ? inviteController.text.trim() : '';
  bool _providersLoading = true;
  bool _googleEnabled = false;
  List<String> _ssoProviders = const [];
  bool _googleReady = false;
  bool _appleEnabled = false;
  StreamSubscription<String>? _googleTokens;
  StreamSubscription<Object>? _googleErrors;

  /// The platform this client signs people in to (null: main Buddy, or
  /// not loaded yet).
  PlatformInfo? _platform;

  @override
  void initState() {
    super.initState();
    if (PlatformMode.active) _loadPlatform();
    tabs = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (!tabs.indexIsChanging && mounted) setState(() {});
      });
    _googleTokens = FederatedSignIn.instance.googleTokens.listen(_finishGoogle);
    _googleErrors = FederatedSignIn.instance.googleErrors.listen(
      _providerError,
    );
    _loadProviders();
    _loadSso();
  }

  Future<void> _loadPlatform() async {
    try {
      final info = await widget.dependencies.service.platformInfo();
      if (mounted) setState(() => _platform = info);
    } catch (_) {
      // The slug's name stands in until the node answers.
    }
  }

  Future<void> _loadSso() async {
    // Enterprise single sign-on is main Buddy's; a platform has its own
    // accounts.
    if (PlatformMode.active) return;
    if (returnedFromSso) {
      try {
        await completeSso(widget.dependencies, Uri.base);
        return;
      } catch (e) {
        _snack(context.l10n.singleSignOnFailed(e));
      }
    }
    final providers = await ssoProviders(widget.dependencies);
    if (mounted) setState(() => _ssoProviders = providers);
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _sso() async {
    final email = await _textDialog(
      title: context.l10n.continueWithSingleSignOn,
      label: context.l10n.workEmail,
    );
    if (email == null || email.trim().isEmpty || !mounted) return;
    try {
      await signInWithSso(context, widget.dependencies, email.trim());
    } catch (e) {
      _snack('$e');
    }
  }

  @override
  void dispose() {
    tabs.dispose();
    handleController.dispose();
    emailController.dispose();
    accountController.dispose();
    passwordController.dispose();
    inviteController.dispose();
    _googleTokens?.cancel();
    _googleErrors?.cancel();
    super.dispose();
  }

  SessionController get session => widget.dependencies.sessionController;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final controller = session;
    final bool ok;
    if (!_creating) {
      ok = await controller.login(
        accountController.text.trim(),
        passwordController.text,
      );
      // A node that verifies emails refuses an account that has not been:
      // send the code and take it here.
      if (!ok && mounted && _needsVerification(controller.error)) {
        final account = accountController.text.trim();
        await _verifyEmail(email: account.contains('@') ? account : null);
        return;
      }
    } else {
      if (_config.inviteOnly && inviteController.text.trim().isEmpty) {
        _snack(context.l10n.enterYourInviteCodeToCreate);
        return;
      }
      ok = await controller.register(
        handleController.text.trim(),
        emailController.text.trim(),
        passwordController.text,
        inviteCode: _inviteCode,
        verifyFirst: _config.emailVerify,
      );
      if (ok && _config.emailVerify && mounted) {
        await _verifyEmail(email: emailController.text.trim());
        return;
      }
    }
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.error ?? context.l10n.authenticationFailed)),
      );
    }
  }

  static bool _needsVerification(String? error) {
    final e = (error ?? '').toLowerCase();
    return e.contains('verify your email') ||
        e.contains('email address before signing in');
  }

  Future<void> _loadProviders() async {
    try {
      final config = await widget.dependencies.service.authConfig();
      if (mounted) {
        setState(() => _config = config);
        if (config.signupClosed) tabs.index = 0;
      }
      final google = config.google;
      final clientId = config.googleClientId;
      var googleReady = false;
      if (google && clientId.isNotEmpty) {
        await FederatedSignIn.instance.initializeGoogle(clientId);
        googleReady = true;
      }
      var apple = config.apple;
      if (apple) apple = await FederatedSignIn.instance.appleAvailable();
      if (!mounted) return;
      setState(() {
        _googleEnabled = google;
        _googleReady = googleReady;
        _appleEnabled = apple;
        _providersLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _providersLoading = false);
    }
  }

  Future<void> _finishGoogle(String token) async {
    final ok = await session.oauth('google', token, inviteCode: _inviteCode);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.error ?? context.l10n.signInFailed)),
      );
    }
  }

  void _providerError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.googleSignInFailed(error))));
  }

  Future<void> _googleOAuth() async {
    try {
      await FederatedSignIn.instance.authenticateGoogle();
    } catch (error) {
      _providerError(error);
    }
  }

  Future<void> _appleOAuth() async {
    try {
      final token = await FederatedSignIn.instance.authenticateApple();
      final ok = await session.oauth('apple', token, inviteCode: _inviteCode);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(session.error ?? context.l10n.signInFailed)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.appleSignInFailed(error))));
      }
    }
  }

  Future<String?> _textDialog({
    required String title,
    required String label,
    bool obscure = false,
  }) async {
    final controller = TextEditingController();
    final value = await showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          obscureText: obscure,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(context.l10n.continueLabel2),
          ),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _forgotPassword() async {
    final email = await _textDialog(title: context.l10n.resetPassword, label: context.l10n.email);
    if (email == null || email.trim().isEmpty || !mounted) return;
    try {
      await widget.dependencies.service.invokeAction(
        'auth',
        'password_forgot',
        body: {'email': email.trim(), ...PlatformMode.authField},
        anonymous: true,
      );
      if (!mounted) return;
      final code = await _textDialog(title: context.l10n.verificationCode, label: context.l10n.code);
      if (code == null || code.trim().isEmpty || !mounted) return;
      final password = await _textDialog(
        title: context.l10n.chooseANewPassword,
        label: context.l10n.newPassword,
        obscure: true,
      );
      if (password == null || password.isEmpty || !mounted) return;
      await widget.dependencies.service.invokeAction(
        'auth',
        'password_reset',
        body: {
          'email': email.trim(),
          'code': code.trim(),
          'password': password,
          ...PlatformMode.authField,
        },
        anonymous: true,
      );
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.passwordUpdatedYouCanSignIn),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.passwordResetFailed(error))),
        );
    }
  }

  /// Sends a verification code to [email] (asked for when not given) and
  /// takes it; with the password typed, a verified account is signed in.
  Future<void> _verifyEmail({String? email}) async {
    email ??= emailController.text.trim().isNotEmpty
        ? emailController.text.trim()
        : await _textDialog(title: context.l10n.verifyEmail, label: context.l10n.email);
    if (email == null || email.isEmpty || !mounted) return;
    try {
      final delivery = await widget.dependencies.service.sendVerification(
        email,
      );
      if (!mounted) return;
      final code = await _textDialog(
        title: context.l10n.verifyEmail,
        label: delivery == 'log'
            ? context.l10n.n6DigitCodeAskTheNode
            : context.l10n.n6DigitCodeSentTo(email),
      );
      if (code == null || code.isEmpty || !mounted) return;
      final verified = await widget.dependencies.service.verifyEmail(
        email: email,
        code: code,
        password: passwordController.text,
      );
      if (verified != null) await session.adopt(verified);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.emailVerified)));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.verificationFailed(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkyBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AnimatedBuilder(
                  animation: session,
                  builder: (context, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppBrand(),
                      const SizedBox(height: 8),
                      Text(
                        PlatformMode.active
                            ? (_platform?.name.isNotEmpty == true
                                  ? _platform!.name
                                  : PlatformMode.slug)
                            : 'Buddy',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        PlatformMode.active
                            ? context.l10n.signInOrCreateYourAccount
                            : context.l10n.yourFederatedAgenticWorkspace,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),
                      _panel(context),
                      const SizedBox(height: 12),
                      if (!PlatformMode.active) const MarketingLinkRow(),
                      const SizedBox(height: 16),
                      if (session.isBusy)
                        const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(BuildContext context) {
    return SoftCard(
      radius: AppShape.card,
      elevated: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // A node that takes no new people offers only signing in.
          if (!_config.signupClosed)
            SegmentedTabBar(
              controller: tabs,
              labels: [appL10n.data('Log in'), appL10n.data('Create account')],
              icons: const [Icons.login_rounded, Icons.person_add_alt_rounded],
            ),
          const SizedBox(height: 20),
          if (!_creating) ...[
            TextField(
              controller: accountController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.l10n.handleOrEmail,
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
          ] else ...[
            TextField(
              controller: handleController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.l10n.handle,
                prefixIcon: const Icon(Icons.alternate_email),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: context.l10n.email,
                prefixIcon: const Icon(Icons.mail_outline),
              ),
            ),
            const SizedBox(height: 12),
            if (_config.inviteOnly) ...[
              TextField(
                controller: inviteController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.l10n.inviteCode,
                  helperText: context.l10n.thisNodeTakesNewPeopleBy,
                  prefixIcon: const Icon(Icons.key_outlined),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          TextField(
            controller: passwordController,
            obscureText: _obscure,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: context.l10n.password,
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: session.isBusy ? null : _submit,
              child: Text(_creating ? context.l10n.createAccount : context.l10n.logIn),
            ),
          ),
          if (!_creating)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _forgotPassword,
                child: Text(context.l10n.forgotPassword),
              ),
            )
          else
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _verifyEmail,
                child: Text(context.l10n.verifyEmail),
              ),
            ),
          if (_providersLoading ||
              _googleEnabled ||
              _appleEnabled ||
              _ssoProviders.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text('OR'),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 10),
            if (_providersLoading) ...const [
              SkeletonField(height: 48),
              SizedBox(height: 10),
              SkeletonField(height: 48),
            ] else ...[
              if (_googleEnabled)
                SizedBox(
                  width: double.infinity,
                  child: buildGoogleSignInButton(
                    ready: _googleReady,
                    busy: session.isBusy,
                    onPressed: _googleOAuth,
                  ),
                ),
              if (_googleEnabled && _appleEnabled) const SizedBox(height: 10),
              if (_appleEnabled)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: session.isBusy ? null : _appleOAuth,
                    icon: const Icon(Icons.apple),
                    label: Text(context.l10n.continueWithApple),
                  ),
                ),
              if (_ssoProviders.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: session.isBusy ? null : _sso,
                    icon: const Icon(Icons.business_rounded),
                    label: Text(
                      _ssoProviders.length == 1
                          ? context.l10n.continueWith(_ssoProviders.first)
                          : context.l10n.continueWithSingleSignOn,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}
