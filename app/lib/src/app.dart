import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_dependencies.dart';
import 'core/deferred/deferred_loader.dart';
import 'core/l10n/l10n.dart';
import 'core/layout/split_pane.dart';
import 'core/platform/platform_mode.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/halo_ring_cache.dart';
import 'core/theme/session_theme_sync.dart';
import 'core/theme/theme_pack_controller.dart';
import 'core/theme/theme_runtime_scope.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/calls/call_overlay.dart';
import 'features/gadgets/presentation/gadgets_overlay.dart';
import 'features/navigation/presentation/app_shell.dart';
import 'features/platform/platform_home.dart' deferred as platform;

/// A platform's own home (its published frontend), loaded on first use.
final _platformHome = DeferredLoader(() => platform.loadLibrary());

/// Loads a platform client's home.
Future<void> loadPlatformHome() async => _platformHome.ensure();

class BuddyApp extends StatefulWidget {
  const BuddyApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  /// The app's navigator, for prompts raised outside any screen (the
  /// desktop host agent's confirmations).
  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  State<BuddyApp> createState() => _BuddyAppState();
}

class _BuddyAppState extends State<BuddyApp> {
  final settings = AppSettingsController();
  final themePacks = ThemePackController();
  late final SessionThemeSync _sessionTheme = SessionThemeSync(
    service: widget.dependencies.service,
    settings: settings,
    packs: themePacks,
  );

  @override
  void initState() {
    super.initState();
    // Hold the first frame until the cached theme is applied, so a saved
    // light or dark choice does not flash the default on startup.
    WidgetsBinding.instance.deferFirstFrame();
    themePacks.addListener(_onThemePackChanged);
    settings.addListener(_onAppearanceChanged);
    unawaited(_restoreTheme());
  }

  Locale? _shownLocale;

  /// Keeps [AppLocales.current] on the language being shown. Widgets read
  /// their strings through `context.l10n` and rebuild by themselves, but code
  /// with no BuildContext reads [appL10n] and sits in const or cached
  /// subtrees, so a change of language rebuilds the whole element tree once.
  void _syncLocale(Locale locale) {
    final changed = _shownLocale != null && _shownLocale != locale;
    _shownLocale = locale;
    AppLocales.current = locale;
    if (changed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => rebuildAllElements());
    }
  }

  void _onThemePackChanged() {
    settings.syncPaletteToPack(themePacks.pack);
    // Builtin Sky (etc.): drop legacy account-level `user_themes` so
    // `themes.active` cannot leak an old pack into unrelated flows.
    if (themePacks.pack.meta.builtin ||
        themePacks.pack.id.startsWith('builtin.')) {
      unawaited(_sessionTheme.clearServerActiveTheme());
    }
    _onAppearanceChanged();
  }

  void _onAppearanceChanged() {
    if (!widget.dependencies.sessionController.isLoggedIn) return;
    _sessionTheme.schedulePush();
  }

  Future<void> _restoreTheme() async {
    try {
      // Theme mode + pack gate first paint; halo rings can fill in after.
      await Future.wait([settings.restore(), themePacks.restore()]);
      // Drop orphan palette ids after a pack swap or store install.
      settings.syncPaletteToPack(themePacks.pack);
      unawaited(HaloRingCache.restore());
      unawaited(PaneLayout.restore());
    } finally {
      WidgetsBinding.instance.allowFirstFrame();
    }
  }

  @override
  void dispose() {
    themePacks.removeListener(_onThemePackChanged);
    settings.removeListener(_onAppearanceChanged);
    settings.dispose();
    themePacks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([settings, themePacks]),
    builder: (context, _) => AppSettingsScope(
      controller: settings,
      child: ThemePackScope(
        controller: themePacks,
        child: MaterialApp(
          navigatorKey: BuddyApp.navigatorKey,
          debugShowCheckedModeBanner: false,
          title: PlatformMode.active ? PlatformMode.slug : 'Buddy',
          theme: AppTheme.lightWith(
            settings.accent,
            pack: themePacks.pack,
            paletteId: settings.paletteId,
          ),
          darkTheme: AppTheme.darkWith(
            settings.accent,
            pack: themePacks.pack,
            paletteId: settings.paletteId,
          ),
          themeMode: settings.themeMode,
          // Language: the person's choice (null follows the device, then
          // English). Persian is right-to-left, and the framework mirrors
          // every directional widget for it.
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          localeListResolutionCallback: (locales, supported) =>
              AppLocales.resolve(locales, supported),
          // Overlay above the navigator so the gadgets edge handle and
          // GadgetsScope cover home and every pushed workspace.
          builder: (context, child) {
            _syncLocale(Localizations.localeOf(context));
            return _LocaleTypography(
              child: _DesktopSnackBarWidth(
                child: ThemeRuntimeScope(
                  dependencies: widget.dependencies,
                  child: AuthGate(
                    dependencies: widget.dependencies,
                    child: CallOverlay(
                      dependencies: widget.dependencies,
                      child: GadgetsOverlay(
                        dependencies: widget.dependencies,
                        navigatorKey: BuddyApp.navigatorKey,
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          // A platform's client opens on the platform's frontend.
          // Deferred so main Buddy builds do not ship PlatformHome's
          // Elpian host in the initial JS chunk.
          home: PlatformMode.active
              ? _DeferredPlatformHome(dependencies: widget.dependencies)
              : AppShell(dependencies: widget.dependencies),
        ),
      ),
    ),
  );
}

class _DeferredPlatformHome extends StatefulWidget {
  const _DeferredPlatformHome({required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<_DeferredPlatformHome> createState() => _DeferredPlatformHomeState();
}

class _DeferredPlatformHomeState extends State<_DeferredPlatformHome> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _ready = _platformHome.isLoaded;
    if (!_ready) {
      _platformHome.ensure()?.then((_) {
        if (mounted) setState(() => _ready = true);
      }).ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return platform.PlatformHome(dependencies: widget.dependencies);
  }
}

/// Keeps snackbar toasts a comfortable, fixed width on wide (desktop / web)
/// windows instead of stretching across the whole screen. On narrow screens
/// the default full-width floating layout is kept.
class _DesktopSnackBarWidth extends StatelessWidget {
  const _DesktopSnackBarWidth({required this.child});

  final Widget child;

  static const double _maxWidth = 420;
  static const double _wideBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < _wideBreakpoint) return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        snackBarTheme: theme.snackBarTheme.copyWith(
          behavior: SnackBarBehavior.floating,
          width: _maxWidth,
        ),
      ),
      child: child,
    );
  }
}

/// Marks every mounted element dirty so the next frame rebuilds the whole
/// tree (a language change reaches const widgets this way).
void rebuildAllElements() {
  void visit(Element element) {
    element.markNeedsBuild();
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
}

/// Persian text needs a font with Arabic-script glyphs under every theme
/// pack. The bundled Vazirmatn backs up whatever family a pack sets, so no
/// letter ever falls back to a missing glyph box.
class _LocaleTypography extends StatelessWidget {
  const _LocaleTypography({required this.child});

  final Widget child;

  static const _fallback = <String>['Vazirmatn'];

  @override
  Widget build(BuildContext context) {
    if (Localizations.localeOf(context).languageCode != 'fa') return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamilyFallback: _fallback),
        primaryTextTheme: theme.primaryTextTheme.apply(
          fontFamilyFallback: _fallback,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamilyFallback: _fallback),
        child: child,
      ),
    );
  }
}
