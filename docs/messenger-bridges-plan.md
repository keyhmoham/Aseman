# Aseman messenger bridges + Decillion agent service — plan

Status: implemented through phase 5; see **§9 Status and what is validated** at the end.
Every external fact below was read from a primary source (mautrix docs/source, Synapse
docs, the two repos) and is cited; nothing is from memory.

## 1. What we are building

```
 Flutter client (Aseman)                        Decillion node (DecillionAIOS)
   │  per-platform presenters (hardcoded)         ▲  signed actions + Developer API
   │  chosen at runtime from /platforms           │  agent service: runs on the person's
   ▼                                              │  personal computer / brain, no spaces
 ┌───────────────── ONE Aseman container ─────────┼───────────────────────────┐
 │ nginx :80 ─┬─ /            Flutter web build    │                           │
 │            ├─ /v1 /fed     → Decillion node ────┘                           │
 │            └─ /_aseman/v1  → gateway (Go)  ← unified API, per-platform adapters
 │                                │ Matrix CS API as appservice (masquerades users)
 │   Synapse (127.0.0.1 only, federation off) ◄─► mautrix bridges (one process each)
 │   Postgres (external: Supabase)                 each exposes /_matrix/provision
 └──────────────────────────────────────────────────────────────────────────────┘
```

* **Browser never talks Matrix.** Synapse and the bridges listen on loopback. The
  gateway is the only door; it authenticates the *Decillion* identity, then acts as
  that person's Matrix user. No Matrix tokens, no bridge secrets reach the client.
* **Per-messenger logic lives server-side** (one adapter per platform in the gateway);
  the client sees one unified API. **Per-platform UI lives in Flutter** (hardcoded
  presenters: login screen, chat affordances, icons) and is selected *dynamically*
  from the gateway's `/platforms` list, so a platform that is disabled or not installed
  simply does not appear.
* **Agent output never enters Matrix.** It is stored in Decillion and merged into the
  timeline client-side (see §5).

## 2. Verified facts the design rests on

| Fact | Source |
|---|---|
| Bridges: telegram, whatsapp, discord, slack, gmessages, gvoice, signal, meta, twitter, bluesky, linkedin, zulip, irc (Go); googlechat (Python, legacy); imessage (legacy, needs macOS/SIP-off Mac/jailbroken iOS/Android-SMS app) | docs.mau.fi `SUMMARY.md`, `go/imessage/index.md` |
| Instagram was split out of mautrix-meta after v26.07; image tag `ig-<version>` | docs `initial-config.md`, `docker-setup.md` |
| Every bridge image is Alpine (musl) + dynamic `olm` + `ffmpeg`; entry script `/docker-run.sh` | each repo's `Dockerfile` |
| Releases are calver on the 16th; **only the latest release is supported** (latest: `v0.2611.0` for most; discord `v0.7.7`; irc has no release → pin a commit; googlechat `v0.5.2`) | docs `releases.md`, `git ls-remote` |
| Go bridges need Go ≥ 1.26 | each `go.mod` |
| One registration file per bridge, listed in Synapse `app_service_config_files`; Synapse restart needed after any change | docs `registering-appservices.md`, Synapse `application_services.md` |
| Only **one instance** of a bridge may run; one DB per bridge (never share Synapse's DB); SQLite OK for small, Postgres recommended | docs `docker-setup.md`, `initial-config.md` |
| **Provisioning API** (`/_matrix/provision/v3|v4`): `whoami`, `login/flows`, `login/start/{flow}`, `login/step/{id}/{step}/{user_input|cookies|display_and_wait|webauthn}`, `logins`, `logout`, `contacts`, `search_users`, `resolve_identifier`, `create_dm`, `create_group`, `backfill`, … Auth = shared secret (≥16 chars) as Bearer **plus** `?user_id=@mxid` | `mautrix/go bridgev2/matrix/provisioning.go`, `provisioning.yaml` |
| Login steps are server-driven (`user_input`, `cookies`, `display_and_wait` e.g. QR, `webauthn`, `complete`) | `provisioning.yaml` |
| Double puppeting: an extra non-exclusive appservice registration (`@.*:domain`, `url: null`), its `as_token` set in each bridge's `double_puppet.secrets` | docs `double-puppeting.md` |
| Relay mode exists on all bridges | docs `relay-mode.md` |
| Synapse 1.166 installs here; it ships a musllinux wheel; only `signedjson`/`zope.interface` lack musl wheels (built from sdist on Alpine) | `pip download` run in this session |
| Licence of the bridges: **AGPL-3.0** | `LICENSE` of whatsapp/telegram/discord |
| Decillion auth: Ed25519-signed requests; `auth.whoami` returns `{id, kind}` | `signing.dart`, `auth.go` |
| Decillion already has: `PersonalComputer` (hidden BrainSpace per person), `AskDirect` on it, per-agent billing, a `channels` plugin (Telegram/Slack/Teams/SMS), a Developer API with a `/v1/platform/{ns}/{action}` door | `spaces/sandbox.go`, `agents.go`, `channels/`, `developer/` |

## 3. Where this deviates from the brief, and why

1. **"All of them" cannot all run in one Linux container.** iMessage needs Apple hardware
   (or the Android-SMS app, which upstream says to replace with gmessages). Google Voice
   *sending* with non-Workspace accounts needs Electron, which upstream's Docker image
   lacks. I register them in the platform list with `status: unsupported` and the exact
   reason, rather than pretending. gmessages covers SMS/RCS; googlechat is Python (adds a
   runtime) and is included but off by default.
2. **One container ≠ cheap container.** Synapse + Postgres + up to 15 bridges + nginx is
   hundreds of MB resident, and Render's *starter* plan will not hold it. Bridges are
   therefore **opt-in by env** (`ASEMAN_BRIDGES=whatsapp,telegram,…`, default none) and the
   supervisor only starts what is enabled. A persistent volume is mandatory.
3. **AGPL-3.0.** The repo is public, so shipping unmodified upstream binaries built from
   pinned tags plus a `NOTICE`/source-offer is manageable; any patch to a bridge triggers
   the network-use clause. I ship **unmodified** bridges and do all customisation through
   config + the provisioning API. This is an engineering note, not legal advice.
4. **Agent isolation is an architecture rule, not a UI flag.** A bridged Matrix room
   forwards what is written in it to WhatsApp/Telegram/…. So agent output **must never be
   an event in the room**, not even a "hidden" one. It is stored in Decillion and merged
   client-side. The only write path to a remote network is the gateway's `send`, which an
   agent flow cannot call; a person may explicitly "send this draft", which is an ordinary
   user send.
5. **Privacy gate for agents.** Chat contents are third parties' messages and would leave
   the container for the Decillion node. So agent access is **per chat, opt-in**, shown in
   the UI, mirroring Decillion's existing per-room `brain_room_set` pattern.
6. **No E2EE in the first cut.** The gateway acts as the client server-side, so bridged rooms
   stay unencrypted inside the container (bridge `encryption.allow=false`). Remote
   end-to-end encryption (WhatsApp/Signal) terminates at the bridge as designed upstream.

## 4. Unified gateway API (`/_aseman/v1`, Decillion-authenticated)

* `POST /session` `{proof}` → `{token, expires_at}`. `proof` is a client-signed
  `POST /v1/auth/whoami {}` header set; the gateway replays it once to the Decillion node
  (nonce guard prevents reuse), then issues its own short-lived HMAC session. Works against
  any unmodified node.
* `GET /platforms` — registry: id, name, enabled/up/down/unsupported(+reason), login flows,
  capability flags (reactions, edits, threads, read receipts, …).
* Logins: `GET /logins`, `POST /logins/start`, `POST /logins/{id}/step`, `POST /logins/{id}/cancel`,
  `DELETE /logins/{platform}/{login}` — a thin pass-through of the bridge's step model.
* Chats: `GET /chats`, `GET /chats/{id}/messages`, `POST /chats/{id}/messages`
  (text/media/reply/edit), `…/read`, `…/typing`, reactions, redact, `POST /chats/dm`,
  `GET /contacts`, `POST /search`, media proxy.
* `GET /events` — one SSE stream of normalised events (message, edit, redact, reaction,
  chat_update, read, typing, login_state, bridge_state), built from per-user `/sync`.
* Agent access: `PUT /chats/{id}/agent_access` (consent flag only; no agent code in the gateway).

Matrix identity: `@aseman_<decillion account id>:server`, owned by an exclusive gateway
appservice that masquerades (`?user_id=`) — no passwords, no token minting. To be proven
against a real Synapse in the first spike (including `/sync` under masquerade) before more is built.

## 5. Decillion agent-as-a-service (no spaces)

* New namespace `agentservice` (signed actions for the app) **and** Developer API routes
  (bearer key, new `agents` permission) over one service:
  `agents` (list: built-in Decillion brain + the person's agents),
  `runs` (run one turn: `{agent|brain, instruction, context{source, messages[]}, computer?, thread_key}`
  → reply, tool/action trace, usage; SSE variant), `threads` (read/clear by `thread_key`).
* A run executes on the person's existing hidden **personal computer** (BrainSpace), in a
  per-`thread_key` thread room, so callers never create/choose a space, work is billed to the
  person, and the exchange is stored and visible on the Decillion side too.
* `thread_key` = `messenger:<platform>:<chat id>`: the same chat reopens the same agent thread.
* No Matrix/bridge credentials ever exist on the Decillion side. Actions an agent proposes
  ("reply with …") come back as drafts the person may send through the normal gateway path.

## 6. UX (Flutter)

* **Settings → Connected messengers**: list from `/platforms`; each card shows state,
  accounts, "Connect" → a per-platform login presenter (QR for WhatsApp/Signal, phone+code for
  Telegram, cookies/webview for Meta/Discord/Slack/LinkedIn/Twitter, token for Bluesky/Zulip/IRC),
  all driven by the bridge's step model so a bridge-side change does not break the client.
* **Unified inbox**: bridged chats appear in the existing Chats list with a platform badge and
  account chip; filter by platform; DM/group/channel kinds.
* **Chat view**: normal bubbles from the remote; a distinct "agent lane" (different surface, a
  persistent *"Only visible to you — not sent to <Platform>"* label) holding agent exchanges.
  Composer has two clearly different actions: **Send** (to the platform) and **Ask agent**.
  Selecting messages → "Ask agent about these", quick actions (summarise, draft reply, extract
  tasks, run in my computer). Drafts show **Send as me** which is an explicit, confirmed send.
* First use per chat shows a one-time consent sheet for agent access; revocable per chat.
* Degrades cleanly: gateway absent (e.g. plain Aseman against a remote node) → feature hidden.

## 7. Phases and how each is validated

| # | Deliverable | Validation (what can run in this sandbox) |
|---|---|---|
| 2a | **Spike**: real Synapse + appservice masquerade incl. `/sync`; a real mautrix bridge built from a pinned tag, registered, provisioning `whoami`/`login/flows` answered | run it, record results; abandon/adjust design if masquerade `/sync` fails |
| 2b | Gateway (Go): session/auth, registry, logins, chats, events, agent-consent, send-guard | `go test` with fake Synapse/bridge servers + integration test against the real ones from 2a |
| 3 | Unified container: Dockerfile, supervisor, config/registration templating, env-driven bridge enablement, healthchecks, NOTICE | no Docker daemon here → build steps replayed in an Alpine rootfs chroot; Synapse+gateway started for real; config linted; honest gap list |
| 4 | Flutter: registry, login presenters, inbox/chat, agent lane + consent | `flutter analyze`, widget tests with a fake gateway |
| 1 | Decillion agent service + Developer API | `go build ./... && go test` for the touched packages, incl. a test that a run never calls any send path |
| 5 | End-to-end wiring Flutter ↔ gateway ↔ Decillion; docs | scripted e2e against real Synapse + fake bridge; limits listed |

Anything I cannot execute here (building the full image, real WhatsApp/Telegram logins which
need real accounts, iOS/Android runs) is reported as **not validated**, never as done.

## 8. Defaults I am choosing (change if wrong)

Alpine base · external Postgres (`ASEMAN_DATABASE_URL`, Supabase), `/data` for media only · Synapse
federation disabled, loopback only · bridges unmodified, pinned, opt-in · agent access off by
default per chat · gateway in Go (matches Decillion, static binary, testable here).

## 9. Status and what is validated

Implemented: Decillion agent service + Developer API (`DecillionAIOS` `docs/agent-service.md`),
the Go gateway (`gateway/`), the single container (`Dockerfile`, `container/`, `docs/messenger-container.md`)
and the Flutter client (`app/lib/src/features/bridges/`, Settings → Messengers).

**Run and passing**

* Gateway: unit tests with `-race`, plus integration tests against a real Synapse (Alpine package, Postgres)
  and a real mautrix-telegram bridge (provisioning, login flows, masquerade `/sync`, restart).
* Agent service: unit tests for the run/thread/answer/cancel paths, the key permission, the Gate refusing
  send/pay/sign inside a service thread, and the agent deny-list. The outbound refusal test was mutation-checked.
* Container: the Dockerfile's steps replayed in an Alpine chroot (no Docker daemon here); the real
  entrypoint started Postgres, Synapse, the Telegram bridge, the gateway and nginx; loopback-only listeners
  and secret file modes checked.
* Client: 46 tests (gateway signing verified cryptographically, repository, polling fallback, agent
  controller, login sheet incl. QR/validation/bridge error/cancel-once, chat page consent / "agent never
  sends" / Use-as-draft / confirmed Send-as-me; the confirmation test was mutation-checked).
* Whole path, nothing faked: the app's own request signing -> real Decillion node -> real gateway ->
  real Synapse + Telegram bridge (`test/features/bridges/real_stack_test.dart`, env-gated).

**Not validated (do not read these as done)**

* The full image was never built with Docker. Only the Telegram bridge was compiled; the other bridges'
  builds (Signal's Rust toolchain in particular) were not run.
* No real WhatsApp, Google, Discord or Telegram login was completed: those need real accounts. Only IRC was
  taken to a completed login. See the table in docs/messenger-container.md.
* Agent *output* was not seen: the test node had no model provider or sandbox, so runs are accepted,
  billed and stored but did not produce an answer. The Gate/policy paths are covered by unit tests only.
* Login steps `client_http` and `webauthn` are not drawn by the client (it says so; WhatsApp can ask for a
  passkey). `cookies` steps are done by pasting a cURL command or cookies, which needs a computer's developer
  tools; an embedded web view that reads cookies itself (native apps) is not built.
* The client was not run on a device or in a browser, so layout is unreviewed. Web uses polling, not SSE.
* Voice-note recording and sending is not built (receiving and playing voice notes is). Photos and files are sent, and polls are created, through the attach menu.
* The web console (`src/api/developer.ts`, `Keys.tsx`) does not offer the new `agents` key permission yet;
  the Flutter console does.

**Since then (see `docs/messenger-plugins.md`)**

* Bridged chats are rows of the Chats tab, mixed with Decillion's own chats (not a separate screen).
* The chat page draws grouped bubbles with the theme pack's own chat bubble, day separators, an unread divider,
  reply quotes, formatted text (strict allow-list parser; no HTML is rendered), reactions with who reacted and the
  network's reaction limit, edit/delete only inside the window the bridge states, files and polls within the
  bridge's limits, search, multi-select, drafts, typing, swipe-to-reply, and the agent cards in the same scroll.
* Per-network features are drawn by plugins (QuickJS, headless) into the chat kit; see the plugin doc for limits.
* Tests: 207 client tests in `test/features/bridges` (every theme pack, light and dark, builds the chat page with every
  kind of message; two mutations on the reaction limit and the edit window were caught). The Go suite is unchanged.
* Not run: the UI on a device or in a browser; any real WhatsApp, Telegram, Discord or Google account.

**Groups** (see `docs/messenger-groups.md`): create, rename, topic, picture, add, remove, leave and admin
roles, offered per network from what each bridge handles; verified against a real IRC bridge, not against
WhatsApp, Signal or Telegram accounts.

**Rich rendering and agentic features in messenger chats** (client only; `app/lib/src/features/bridges/`)

The rule that decides everything below: *who wrote it*. A message from a network is anyone's text; an agent
reply is the person's own agent, but the agent read that same anyone's text to write it, so it can be talked
into things (prompt injection). So the two are drawn differently.

* **Agent replies** (the cards beside the chat) are drawn like the node's own chats draw an agent's message:
  extended markdown (`RichPostContent`: code with highlighting, tables, lists, callouts, charts), **AG-UI**
  cards with their actions (approvals, sign-in cards; answering a card or tapping an offered `<replies>` chip
  asks the same agent again in the same thread and sends nothing to the network), a skeleton while a card is
  still being written, an **Elpian** program (```` ```elpian ````) drawn by the Elpian engine, and a **web page**
  (```` ```html ````) shown as code and run only when the person taps *Run page*. Links go through the node
  chats' own handler, so agent-built sites (`/v1/proxy/…`) and delivered files open as they do there.
* **What an agent reply may not do**: load media from another site (an address can carry what the agent read, so
  only the node's own files and pages load; the card says "Media from another site is not loaded here"); a web
  page runs under a policy with no network at all (`lockedHtml`), links in it open only on a tap (native) and
  popups/forms are off (web). *Copy*, *Use as draft* and *Send as me* carry the reply's words only: never an
  AG-UI card's JSON, an Elpian program or the offered-answers line.
* **Messages from a network** are drawn with the same markdown renderer in its *untrusted* mode
  (`parseRichMarkdown(trusted: false)`) when the text has structure (a code block, heading, table, list of two or
  more): `:::` directives, pictures and media links are plain text, links keep their address only for
  http(s)/mailto, written-out addresses become links. **AG-UI, Elpian and web pages are never drawn from a
  network message**: a stranger's ```` ```agui ```` approval card would act with the person's authority.
  Everything else (the bridge's HTML, polls, previews) is unchanged.

**After reading the node** (`DecillionAIOS`, branch `dev`: `services/plugins/actions/spaces/agent_service.go`):

* A run's `reply` is only the *last* thing the agents said since the run began, but an agent shows a card and
  then writes a line (two messages). The card now reads the whole thread when a run finishes (every agent line
  since the person's instruction), as it already did when a chat was opened again.
* A run's `files` (ids of the files the agents made) are shown as chips that open the way the node's chats open a
  delivered file.
* An agent thread is a room in the person's hidden workspace, but the node did not say which. With
  `service_thread` returning `space_id` and `room_id` (a small node change, see below) the chat's agent menu
  offers **Agent desk**: the room's desk as a direct chat shows it (web pages and Elpian reports the agents
  showed with `desk_show`, the apps they opened, the computer). That is the node's real route for "web building"
  and Elpian; the ```` ```html ````/```` ```elpian ```` blocks above are only a fallback for an agent that writes
  one in its answer. The same ids go to approval cards and Elpian programs in a reply.
* The desk and the ids appear only when the node returns them; against a node without the change nothing is
  offered and nothing breaks.
* The node's prompt tells the agent the text is other people's and nothing it writes reaches them; it says
  nothing about how to format, so the node's own card/desk tools are what produce rich output.

**The node change is not applied.** It is `space_id`/`room_id` on `ServiceThreadView`
(`agent_service.go`, with a test and a line in `docs/agent-service.md`), tested here with Go 1.26 against the
spaces, developer and governance packages. This session could not push to `DecillionAI/DecillionAIOS` (write
access was refused), so the commit exists only as a patch on top of `dev` (`890b719`) to apply by hand.

Not done: voice notes, calls, threads, forwarding and edit history of the node's chats have no bridge behind
them or are separate work. Not run: any of this on a device or in a browser (the web view, Elpian view and the
desk were not started here); the widget tests build the reply card in every state, the desk entry and its ids,
and the parser/guard rules are unit tested and were mutation-checked (external media guard, draft stripping,
untrusted directive reading, the thread read).

**Plugins for every network and chat-list sync** (see `docs/messenger-plugins.md`): each network has a plugin that
draws every key its bridge adds (read from the bridge's source at the pinned release), the shared bridgev2 keys
(calls, disappearing timers, view-once, per-message senders) are drawn on every network, and connecting a messenger
reads its whole chat list into the Chats tab (bridge limits lifted, `POST /platforms/{id}/sync`, `sync` events, a
"Syncing…" line). Run: Go tests (`-race`), 328 client tests in `test/features/bridges` with the plugins in the real
QuickJS runtime, and the bridge setting lines applied to each bridge's real example config with `yq`. Not run: any
real WhatsApp/Telegram/etc. login, so **how many chats a real account gets is read from the bridges' source, not seen**;
the Syncing line was not looked at on a device or in a browser; the full image was not rebuilt.
