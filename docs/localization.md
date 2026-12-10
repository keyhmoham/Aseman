# Localization (English / Persian)

Buddy's Flutter app ships in **English (LTR)** and **Persian (RTL)**. The language
is a setting (Settings → Appearance → Language: *System default*, *English*,
*فارسی*) and is saved with the other appearance settings. Choosing Persian flips
the whole interface to right-to-left; choosing English flips it back. A change
takes effect immediately, with no restart.

## How it is built

- Official Flutter `gen-l10n`: `app/lib/l10n/app_en.arb` is the template,
  `app_fa.arb` the translation. `app/l10n.yaml` configures it. Both files must
  have exactly the same keys (a test enforces it).
- In widgets use `context.l10n.someKey`. Code with no `BuildContext` (a service
  building a message a person will read) uses the global `appL10n`.
- English text that lives in constant tables (labels in `const` lists, status
  words, choice labels) stays English in code and is translated where it is
  shown: `context.l10n.data('Some label')`. The lookup table is
  `lib/src/core/l10n/static_labels.dart` (generated from the ARB files by the
  tooling used for the migration; add a row by hand, or give the string an ARB
  key and add `'Some label' => key`). An unknown string is returned unchanged, so
  server data and user content are never altered.
  `dataLoose` additionally translates composite text such as `125 credits` or
  `1 waiting · bank`, and is used by the admin console.
- **Never compare or store a translated string.** Choice ids, protocol values
  (`'c': 'Text'`), map keys and persisted settings keep their English constant;
  only the text a person reads is translated.
- Persian text uses the bundled Vazirmatn font as a fallback (see `app.dart`).

## Right-to-left rules

Use directional widgets so the layout mirrors by itself:
`AlignmentDirectional`, `EdgeInsetsDirectional`, `PositionedDirectional`,
`TextAlign.start/end`, `BorderRadiusDirectional`. Material arrow and chevron icons
mirror automatically. Keep physical (left/right) geometry only for things that are
not text layout: charts, painters, the desk board and its canvas, and overlays
positioned from pixel coordinates.

## Checking it

- `flutter test test/l10n` – catalog parity, locale resolution, persistence and
  direction tests.
- `flutter test test/l10n/persian_audit_test.dart` – mounts the main screens
  (settings and every pane, chats, rooms, market, agents, account, every admin
  console page, the auth screen, …) in Persian, fails when English prose is still
  visible and when a screen is not right-to-left. Words in `_dataWords` come from
  the fixtures (names, server text), not from the UI.
- `app/e2e` – a browser end-to-end check. It builds the real app on the in-memory
  fake backend and drives it with Playwright in both languages, saves screenshots
  and reports English still showing in Persian, including the in-app language
  switch. See `app/e2e/README.md`.

## Known limits

- Text that comes from the server or the AI agents (messages, names, health
  check descriptions, error text from the gateway) is shown as received.
- API parameter names in the admin forms are generated from the API and stay
  English.
- The Jalali calendar and Persian digits are not forced; dates and numbers use
  the Gregorian calendar and Western digits.
