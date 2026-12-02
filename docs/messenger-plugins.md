# Messenger plugins

A messenger plugin draws what one network adds to a message (a WhatsApp business label, a Telegram
dice, a Discord link preview, a poll) without the app having a line of code for that network.

```
bridge (mautrix)  ->  Synapse event  ->  gateway: unified message + `native` (the bridge's own keys)
                                              |
                          the app fetches the plugin by hash, runs it headless (QuickJS)
                                              |
        plugin.renderMessage({message, chat})  ->  JSON UI tree  ->  Flutter widgets (the chat kit)
        person taps something  ->  plugin.onAction(...)  ->  a short list of actions the app performs
```

Three layers, each with one job:

1. **Compatibility** (gateway). Every message is the same unified shape whatever the network. The
   gateway also passes through what the bridge added (`fi.mau.*`, `com.beeper.*`, `org.matrix.msc*`) as
   `native`, drops keys that carry nothing a person can read, and rewrites image URLs in link previews.
   What the network can do comes from the bridge's own `com.beeper.room_features` (`caps`).
   Two things follow from that and need no plugin: a file goes as the kind the bridge's declaration takes
   its media type as (WhatsApp takes no HEIC photo as an image, so it goes as a document; a type the room
   takes as no kind is refused with a reason), and a chat states the smaller of its network's file limit and
   the gateway's own (`hub.MaxUpload`). History is read with every event type the aggregator folds in,
   polls (start, vote, end) included, so a poll survives the chat being read again.
2. **Logic** (plugin). A small JavaScript file per network, plus one generic one. It runs with no
   window, no network and no host calls: JSON in, JSON out.
3. **Rendering** (app). The chat kit draws the plugin's tree with the app's own widgets, so every theme
   pack shapes it. A plugin cannot draw anything outside the kit.

## What ships

One plugin per network, plus a generic one. Each header comment names the bridge release it was read from.

| Plugin | Networks | Draws |
|---|---|---|
| `generic` | all | polls, link previews, locations, **calls**, **disappearing-message timers**, **view-once media**, **per-message senders**, spoilers, and the bridge's "could not convert / decrypt" notices: everything bridgev2 (the part every bridge shares) adds |
| `whatsapp` | whatsapp | business labels and buttons note, broadcast-list note, group invite card, reply-to-business, AI-generated responses, sticker-pack card (opens `wa.me/stickerpack`), "could not be downloaded yet" |
| `telegram` | telegram | dice, contact card (copy number), venue, sponsored, sticker/emoji-pack card (opens `t.me/addstickers`), spoiler and round-video media hints, live photo, GIF, "sent as a file", empty-message note |
| `signal` | signal | contact card (name, numbers, emails; copy number), payment and gift-badge notes (the bridge does not convert them), sticker-pack card (`signal.art`), multi-choice poll note |
| `discord` | discord | webhook senders, GIFs |
| `slack` | slack | "Huddle ended", bot label, "layout could not be read" |
| `meta` | facebook, instagram | shared post/story card (title, caption, opens the post), story reply/reaction labels, "post not loaded", unsupported-content notes |
| `gvoice` | gvoice | voicemail label (calls come from `generic`) |
| `twitter`, `bluesky` | twitter, bluesky | the notices their bridges send for what they could not convert |
| `gmessages`, `linkedin`, `zulip`, `irc` | gmessages, linkedin, zulip, irc | nothing of their own: **their bridges set no network-specific key on a message** (read from source). They still get polls, previews and locations from `generic`. |

The last row is a finding, not a gap in the plugin: a plugin can only draw what the bridge sends. What those
networks can do beyond text (reactions, edits, files, typing) is the room's own declaration (`caps`).

`gateway/internal/plugins` pins this with tests: every runnable network is named by a plugin, every key in
`bridgeKeys` (what each bridge adds, read from its source) appears in its plugin's code, and a plugin asks
only for capabilities it uses.

They live in `gateway/plugins/<id>/` (`manifest.json` + `main.js`) and are compiled into the gateway
(`embed.FS`). **The gateway serves only these.** There is no upload path.

## Contract

Manifest: `id`, `name`, `version`, `networks` (`"*"` for all), `runtime: "quickjs"`, `entry`, `hooks`,
`capabilities`. The gateway rejects a manifest that asks for a capability or hook it does not know.

Hooks (all take and return JSON):

* `renderMessage({message, chat}) -> {above: [], body: node|null, below: [], media: {spoiler, shape}}`
* `onAction({handler, data, message, chat}) -> {actions: [...]}`
* `composerActions({chat}) -> [{id, label, icon, action}]` (entries of the attach menu)

Chat kit nodes: `ChatTag`, `ChatPoll`, `ChatCard`, `ChatLocation`, `ChatLinkPreview`, `ChatBig`, plus the
Elpian layout widgets. A tree is limited to 160 nodes, depth 10 and 64 KiB; one that breaks a limit or is
not in the contract is dropped and the message is drawn by the app.

Actions the app will perform, each only if the manifest asked for its capability:

| Action | Capability | Checked by the app |
|---|---|---|
| `vote {poll, answers}` | `messenger.vote` | at most 20 answers |
| `open_url {url}` | `messenger.open_url` | `http(s)` with a host only |
| `copy {text, toast}` | `messenger.copy` | at most 2000 characters |
| `dialog {kind: "poll"}` | `messenger.composer` | opens the app's own poll form |
| `react {message, key}` | `messenger.react` | key at most 32 characters; the reaction limit applies |

Anything else is dropped. A plugin never sends a message and never touches the network.

## Loading

`GET /_aseman/v1/plugins` lists them with the SHA-256 of each file; `GET /plugins/<id>/code` returns it.
`MessengerPluginHost` fetches the code, **refuses it if its hash differs**, boots one QuickJS runtime per
plugin, and caches what each message drew until the message changes. A plugin that fails to load, throws or
times out (400 ms) draws nothing for that message. A failed fetch (not signed in yet) is retried by the next
screen.

## Chat list sync

A plugin draws messages; the **chat list** comes from the bridge. After a login a bridge makes one Matrix room
per chat of the network, over seconds or minutes, and every such room is a row of the Chats tab (mixed with
Decillion's own). Three things make that complete:

1. **The bridge is told to make a room for every chat.** Bridges cap this by default (Telegram creates 15,
   Google Messages 25, Google Voice 20, X 20, LinkedIn 10, Discord 5 private chats; Instagram's thread backfill
   is off). `container/lib/bridges.sh` sets each one's own setting to "no limit" (`-1`/`0`, or
   `ASEMAN_SYNC_CHATS`, default 5000, where the bridge takes only a count). WhatsApp and Slack already take
   everything by default. Bluesky, Zulip and IRC have no such setting.
2. **The gateway follows the list filling.** `POST /platforms/{id}/sync` asks the bridge how the person's
   accounts stand, re-reads the person's invitations (joining any bridge room the live sync missed), and answers
   `{chats, syncing, joined, logins}`. The event stream sends `sync` events (`syncing` on the first new chat of a
   burst, `idle` with the count once nothing new came for 10 s).
3. **The app syncs when a messenger comes up.** `MessengerRepository` starts the plugins when the Chats tab opens
   and, whenever a plugin has loaded for a connected network, a login completes, or the app opens with one, it
   calls the sync, reads the chats, and asks again every 3 s while `syncing`. The Chats tab shows
   "Syncing WhatsApp · 34 chats" until it settles. Syncing never sends anything to a network.

Limits: how many chats exist is the bridge's. Telegram's full-history export (`takeout.dialog_sync`) needs the
person to accept a prompt on their phone and is left off. A network's chat that has no room yet (a bridge only
makes one when it has something to say, for networks with no list call) appears when the other side writes.

## Adding a plugin

1. Read what the bridge really emits (`pkg/msgconv` of the bridge, or capture it) and list the keys.
2. Add `gateway/plugins/<id>/{manifest.json,main.js}` (and the id to `gateway/plugins/embed.go`); make the gateway keep
   the keys in `native` if they are new (`internal/unified/native.go`), and add them to `bridgeKeys` in
   `internal/plugins/plugins_test.go`.
3. Test it against a **captured** message, not an invented one: `app/test/features/bridges/plugins_real_test.dart`
   boots the real files in the real QuickJS (`LD_LIBRARY_PATH` must point at flutter_js's `libquickjs_c_bridge_plugin.so`).

## Limits, stated plainly

* **Trusted first-party code only.** QuickJS has no instruction budget: a plugin that loops forever cannot be
  stopped from outside (the call times out and is ignored, the thread keeps spinning). That is why the gateway
  serves only what it was built with. Do not add a way to install third-party plugins without adding a budget.
* **A plugin can only draw what the bridge sends.** Whatever the bridge converts to plain text or drops is not
  in `native`, and no plugin can bring it back. Deeper features (WhatsApp channels, status, Telegram topics and
  stories, Discord threads and slash commands, voice) need the bridge forked and a new event type; that is a
  separate piece of work, not a plugin.
* **Votes need the bridge.** Voting works where the bridge handles Matrix poll responses (it advertises
  `poll` in its room features). Where it does not, the poll is drawn read-only.
* Web builds run the plugins on WebAssembly QuickJS; this was not run in a browser.
