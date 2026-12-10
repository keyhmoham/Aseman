import 'package:flutter/widgets.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/app_localizations_en.dart';

export '../../../l10n/app_localizations.dart';
export 'static_labels.dart';

/// The languages the app is translated into. English is the template;
/// Persian is right-to-left, and Flutter flips the whole widget tree for it.
abstract final class AppLocales {
  static const english = Locale('en');
  static const persian = Locale('fa');

  static const supported = <Locale>[english, persian];

  /// The language currently shown, kept by the app root. Read through
  /// [appL10n] by code that has no [BuildContext] (a service that throws a
  /// message a person will read).
  static Locale current = english;

  /// A language's own name, shown in that language wherever it is offered so
  /// a person can always find theirs (never translated).
  static String autonym(Locale locale) => switch (locale.languageCode) {
    'fa' => 'فارسی',
    _ => 'English',
  };

  /// The supported locale for a stored code ('en', 'fa'); null for none.
  static Locale? fromCode(Object? code) {
    if (code is! String) return null;
    for (final l in supported) {
      if (l.languageCode == code) return l;
    }
    return null;
  }

  /// Picks the app's locale for a device's preferred ones: the first one the
  /// app is translated into, else English.
  static Locale resolve(List<Locale>? preferred, Iterable<Locale> supported) {
    for (final p in preferred ?? const <Locale>[]) {
      for (final s in supported) {
        if (s.languageCode == p.languageCode) return s;
      }
    }
    return english;
  }
}

/// The strings for the language the app is showing, for code with no
/// [BuildContext]. Widgets use `context.l10n`, which also rebuilds them when the
/// language changes; this does not.
AppLocalizations get appL10n => lookupAppLocalizations(AppLocales.current);

final AppLocalizations _englishFallback = AppLocalizationsEn();

extension BuddyL10n on BuildContext {
  /// The translated strings for the current locale. Outside a localized app
  /// (an isolated widget test, a preview) English is used rather than failing.
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      _englishFallback;

  /// Whether the current locale reads right-to-left.
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
}
