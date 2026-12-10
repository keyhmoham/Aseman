import 'dart:convert';
import 'dart:io';

import 'package:buddy/src/core/l10n/l10n.dart';
import 'package:buddy/src/core/settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _arb(String name) =>
    jsonDecode(File('lib/l10n/$name.arb').readAsStringSync())
        as Map<String, dynamic>;

final _placeholder = RegExp(r"(?<!')\{(\w+)\}");

Set<String> _placeholders(String text) =>
    _placeholder.allMatches(text).map((m) => m.group(1)!).toSet();

Widget _app(Locale locale, Widget Function(BuildContext) builder) =>
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(builder: builder),
    );

void main() {
  group('catalog', () {
    final en = _arb('app_en');
    final fa = _arb('app_fa');
    final enKeys = en.keys.where((k) => !k.startsWith('@')).toSet();
    final faKeys = fa.keys.where((k) => !k.startsWith('@')).toSet();

    test('every English string has a Persian translation', () {
      expect(enKeys.difference(faKeys), isEmpty);
    });

    test('Persian has no strings the English template lacks', () {
      expect(faKeys.difference(enKeys), isEmpty);
    });

    test('translations keep a subset of the English placeholders', () {
      final bad = <String>[];
      for (final key in enKeys) {
        final english = en[key];
        final persian = fa[key];
        if (english is! String || persian is! String) continue;
        if (!_placeholders(english).containsAll(_placeholders(persian))) {
          bad.add(key);
        }
      }
      expect(bad, isEmpty);
    });

    test('no translation is empty', () {
      final empty = [
        for (final k in faKeys)
          if ((fa[k] as String).trim().isEmpty) k,
      ];
      expect(empty, isEmpty);
    });
  });

  group('locale choice', () {
    test('a device list resolves to the first supported language', () {
      expect(
        AppLocales.resolve(const [
          Locale('de'),
          Locale('fa', 'IR'),
          Locale('en'),
        ], AppLocales.supported),
        AppLocales.persian,
      );
      expect(
        AppLocales.resolve(const [Locale('fr')], AppLocales.supported),
        AppLocales.english,
      );
      expect(
        AppLocales.resolve(null, AppLocales.supported),
        AppLocales.english,
      );
    });

    test('the language a person picks is remembered', () async {
      SharedPreferences.setMockInitialValues({});
      final first = AppSettingsController();
      expect(first.locale, isNull);
      first.setLocale(AppLocales.persian);
      await first.flush();

      final second = AppSettingsController();
      await second.restore();
      expect(second.locale, AppLocales.persian);

      second.setLocale(null);
      await second.flush();
      final third = AppSettingsController();
      await third.restore();
      expect(third.locale, isNull);
    });
  });

  group('direction', () {
    testWidgets('English reads left to right', (tester) async {
      late TextDirection direction;
      late String title;
      await tester.pumpWidget(
        _app(AppLocales.english, (context) {
          direction = Directionality.of(context);
          title = context.l10n.languageTitle;
          return const SizedBox();
        }),
      );
      expect(direction, TextDirection.ltr);
      expect(title, 'Language');
    });

    testWidgets('Persian reads right to left and is translated', (
      tester,
    ) async {
      late TextDirection direction;
      late String title;
      late bool rtl;
      await tester.pumpWidget(
        _app(AppLocales.persian, (context) {
          direction = Directionality.of(context);
          title = context.l10n.languageTitle;
          rtl = context.isRtl;
          return const SizedBox();
        }),
      );
      expect(direction, TextDirection.rtl);
      expect(rtl, isTrue);
      expect(title, 'زبان');
    });

    testWidgets('a row lays out from the right in Persian', (tester) async {
      Future<double> firstX(Locale locale) async {
        final key = GlobalKey();
        await tester.pumpWidget(
          _app(
            locale,
            (_) => Row(
              children: [
                SizedBox(key: key, width: 40, height: 10),
                const SizedBox(width: 40, height: 10),
              ],
            ),
          ),
        );
        return tester.getTopLeft(find.byKey(key)).dx;
      }

      expect(await firstX(AppLocales.english), 0);
      expect(await firstX(AppLocales.persian), greaterThan(100));
    });
  });

  test('context-free strings follow the language shown', () {
    AppLocales.current = AppLocales.persian;
    expect(appL10n.languageTitle, 'زبان');
    expect(appL10n.data('Monday'), isNot('Monday'));
    AppLocales.current = AppLocales.english;
    expect(appL10n.languageTitle, 'Language');
    expect(appL10n.data('Monday'), 'Monday');
  });
}
