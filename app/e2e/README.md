# Browser end-to-end check

Runs the real Flutter web app on the in-memory fake backend (`test/fake_buddy_service.dart`)
with Playwright and Chromium, in English and Persian.

```bash
cd app
flutter build web -t e2e/e2e_main.dart --no-web-resources-cdn --no-tree-shake-icons -o /tmp/buddy_e2e_web
cd e2e/playwright
NODE_PATH=$(npm root -g) node crawl.js /tmp/buddy_e2e_web fa /tmp/buddy_e2e_shots 8099
NODE_PATH=$(npm root -g) node crawl.js /tmp/buddy_e2e_web en /tmp/buddy_e2e_shots 8099
```

`crawl.js <webdir> <lang> <outdir> [port] [scenario-filter]` walks home, chats, store,
every settings pane, a room, a direct chat, an agent chat, notifications, search, the
post editor and the gadgets panel. It writes one screenshot per scenario, prints the
English text still visible when `lang` is `fa`, and (for `en`) runs the **language
switch** scenario: English → Persian → English through Settings → Appearance, checking
that the navigation rail moves to the right and back. Open URLs with `?lang=fa`,
`?lang=en` or `?auth=out` (signed-out screen).

The fake backend returns English fixture data, so names and message text stay English
in Persian screenshots; the widget-level audit (`test/l10n/persian_audit_test.dart`)
covers more screens and is the stricter check.
