# The Aseman container

One container serves the Flutter client **and** hosts the messenger stack behind
it. People never talk to Matrix: they talk to Aseman's own unified API.

```
              ┌──────────────────────── one container ───────────────────────┐
 browser ───▶ │ nginx :80                                                     │
              │   /            Flutter web client                             │
              │   /v1 /fed     ─────────────▶ Decillion node (DECILLION_API_URL)
              │   /_aseman/v1  ─▶ gateway :8480 (loopback)                    │
              │                    │  Matrix client API as an appservice      │
              │                    ▼                                          │
              │               Synapse :8008 (loopback, no federation)         │
              │                    ▲   appservice API                         │
              │   mautrix-telegram :29317, -whatsapp :29318, … (loopback)     │
              │   PostgreSQL :5432 (loopback), one database per service       │
              └───────────────────────────────────────────────────────────────┘
```

Processes run under `supervisord`, each as its own unprivileged user. The only
published port is nginx's. `/_matrix` and `/_synapse` return 404 there.

## Run it

```bash
docker build -t aseman .                      # context: the repository root
docker run -d --name aseman -p 3000:80 -v aseman-data:/data \
  -e ASEMAN_SERVER_NAME=chat.example.com \
  -e ASEMAN_BRIDGES=telegram,whatsapp \
  -e ASEMAN_TELEGRAM_API_ID=… -e ASEMAN_TELEGRAM_API_HASH=… \
  aseman
```

or `docker compose up -d --build` (same variables, see `docker-compose.yml`).

| variable | meaning |
|---|---|
| `ASEMAN_SERVER_NAME` | The homeserver's name, part of every Matrix id it makes. **Choose once**: a volume refuses to start under another name. Default `aseman.local` |
| `ASEMAN_BRIDGES` | Which bridges run: names separated by commas or spaces (`telegram,whatsapp`), or `all`. **Default: none.** Each is a process (tens of MB) with a database |
| `ASEMAN_TELEGRAM_API_ID`, `ASEMAN_TELEGRAM_API_HASH` | Telegram only: an app registered at https://my.telegram.org/apps. Without them Telegram is skipped, with a log line saying so |
| `DECILLION_API_URL` | The Decillion node people sign in to. Default `https://preview.decillionai.com` |
| `ASEMAN_ALLOWED_ACCOUNTS` | Comma-separated Decillion account ids allowed to use the messengers. Empty: everyone the node signs in |
| `ASEMAN_DATABASE_URL` | `postgres://user:password@host:port` of an external PostgreSQL (a role that may create databases; no percent-encoding). Default: a bundled one in `/data/postgres` |
| `PORT` | nginx's port (Render sets it). Default 80 |

**Everything that matters is in `/data`**: the homeserver and its signing key,
every bridge's logins to the outside networks, the database, and the generated
secrets. Losing it logs everyone out of every messenger; copying it copies their
sessions. Back it up like a password store.

## Which bridges are in the image

`--build-arg BRIDGES="…"` chooses what is compiled in; `ASEMAN_BRIDGES` chooses
what runs. The default build has WhatsApp, Telegram, Signal, Messenger,
Instagram, Google Messages, Discord, Slack, X and LinkedIn. The experimental
ones (Google Voice, Bluesky, Zulip, IRC) are left out unless named. The versions
come from one table, `aseman-gateway platforms`, which the image build and the
entrypoint both read, so there is nowhere else to update.

Two upstream bridges cannot run here and are listed as such by the app, with the
reason: **iMessage** (needs a Mac) and **Google Chat** (a legacy Python bridge
with a different API the gateway does not speak yet). Google Voice sending from a
personal account needs Electron, which a container cannot run.

## Size

Rough, not measured: Synapse ~300 MB and PostgreSQL ~100 MB resident before any
bridge; each Go bridge tens of MB. The image is large (Synapse's Python,
ffmpeg, PostgreSQL, nginx, the bridges). A 512 MB host will not hold it.

## What the container does at start

`entrypoint.sh` is safe to run again and changes nothing a person's accounts
depend on: it checks the server name against the volume's; makes secrets once;
creates the database cluster and one database each for Synapse and every bridge
that will start; makes Synapse's signing key and `homeserver.yaml`; for each
enabled bridge makes its config **once** and re-applies the settings it manages
(homeserver, database, `permissions`, provisioning secret, double puppeting, no
encryption); regenerates its registration and lets Synapse load it; writes
`bridges.json` for the gateway; renders nginx; and starts `supervisord`.

Choices made for safety: Synapse and the bridges listen on `127.0.0.1` only;
federation, registration, presence and URL previews are off; nobody is a bridge
admin and only this server's people may use a bridge; a bridge's provisioning API
answers only to its own secret, which only the gateway knows (never to a Matrix
token); end-to-bridge encryption is off, since the gateway reads and writes plain
rooms; the sync-response cache is off.

## Licences

The bridges and Synapse are AGPL-3.0, shipped unmodified. See
`container/NOTICE.md` (it is in the image at `/usr/share/doc/aseman/NOTICE.md`).

## What was and was not validated

Validated, by running it (there is no Docker daemon in the development
sandbox, so the Dockerfile's steps were replayed by hand inside a real Alpine
3.24 root):

* the gateway stage: its tests pass on musl, and it prints the platform table;
* the bridges stage for **Telegram**, from its pinned tag with cgo against
  libolm, using `container/build-bridges.sh` itself;
* the final stage and the **real `entrypoint.sh`**: cluster and databases
  created, Synapse (Alpine's 1.163.1, on PostgreSQL) and the Telegram bridge
  registered and running under supervisord, nginx serving the page and the
  gateway, Matrix paths returning 404, sign-in through nginx, `/platforms`
  showing Telegram up, a Telegram login step started through the gateway;
* a restart over the same volume; the refusals (a changed server name, an invalid
  name, Telegram without credentials, a bridge not in the image);
* the gateway's integration tests against that Synapse.

Not validated: `docker build` itself (BuildKit, the multi-stage copy, the
Flutter stage) and the HEALTHCHECK; the build of **Signal** (its Rust step is
upstream's own `build-rust.sh`, but was not run) and of every bridge other than
Telegram; logging in to any real network (no accounts, and the sandbox cannot
reach them); the Flutter client.

## Deploying on Render

Use the Dockerfile in the **repository root**, not `app/Dockerfile` (which builds the
app alone behind a plain nginx: no gateway, Synapse or bridges).

| Render setting | Value |
|---|---|
| Root Directory | empty |
| Dockerfile Path | `./Dockerfile` |
| Docker Build Context Directory | `.` |
| Health Check Path | `/_aseman/v1/health` |
| Plan | Standard (2 GB) or larger: Synapse, Postgres and each bridge are separate processes |
| Disk | mounted at `/data` (the homeserver, the bridges' logins and the secrets live there) |
| Environment | `DECILLION_API_URL`, `ASEMAN_SERVER_NAME` (choose once), `ASEMAN_BRIDGES` (e.g. `whatsapp,gmessages`) |

A service made in the dashboard does not read `render.yaml`; edit its settings
(Settings → Build & Deploy). A disk turns off zero-downtime deploys.

**Check it:** `curl https://<host>/_aseman/v1/health` must answer
`{"bridges":[…],"status":"ok"}`. An HTML page means the app-only image is running.
The first start log line, `[aseman] server name: …; bridges: …`, shows what was read from
`ASEMAN_BRIDGES`. A name that is not built into the image is logged and skipped.

## Signing in to each network

What each bridge asks for is read from the bridge itself (pinned tags, see
`gateway/internal/bridge/testdata/golden`), and every flow below was started through the
app's client, the gateway, nginx and the real bridge (`app/test/features/bridges/login_matrix_test.dart`).
"Proven" says how far a real run went; no real account or phone number was used.

| Network | Ways to sign in | First step | Proven here |
|---|---|---|---|
| WhatsApp | QR; pairing code | QR code (a live one from WhatsApp, refreshed ~every 20 s); phone-number form, then a code to type into the WhatsApp app | both start; QR refreshes through the gateway; the number form is validated by the bridge. Not run: a real pairing |
| Google Messages | Google account only (upstream's QR login is dead) | **web-page step: paste a cURL command or cookies** | starts; wrong pastes explained; fake cookies reach Google and are refused in the bridge's words. Not run: a real Google account |
| Discord | user token | token form | starts; a refused token reads as the person's error. Not run: a real token |
| Telegram | phone, QR, bot token, session | forms / QR | forms start. QR needs a real Telegram API id |
| Messenger / Facebook | cookies, or email+password (Messenger Lite) | **web-page step**, or a form | both start |
| Instagram | same bridge as Messenger | not run here (not built in the test image) | – |
| Slack | email link, token (cookies), app tokens | form / **web-page step** / form | all start |
| X (Twitter), LinkedIn | cookies, or password | **web-page step** or form | all start |
| Bluesky, Zulip, IRC | form | form | start; IRC runs through to a completed login, a message each way (below) |
| Signal, Google Voice | – | – | not built or run here |

**Web-page (cookie) steps.** A web page cannot read another site's cookies, so the app asks
the person to sign in on the network's own page and paste what the browser shows
(a cURL command copied from the Network tab, a JSON object, or a `Cookie:` header), the same
input mautrix's own login command accepts. The gateway reads it with mautrix's own cURL
parser and explains what is missing; nothing reaches the bridge until it is complete.
Copying a request needs a computer's developer tools: a phone browser has none. A native
app could read the cookies from an embedded web view; that is not built.

**Long steps.** A step that waits for a person (typing a pairing code into another app) is
run by the gateway independently of the browser's request and answered in short calls
(`pending`, then asked again), so a phone that switches to another app and back, or a
proxy's timeout, does not end the login.

**Completed logins.** Only IRC (a local Ergo server) could be taken to the end without a
third party's account: login, CONNECTED, chat opened, a message sent from the app arrived
on the IRC network and one from the network arrived in the app
(`irc_end_to_end_test.dart`). The same code paths serve every network, but a real
WhatsApp, Google or Discord account was not available, so none of those has been completed.

When something fails, the gateway's message ends with a reference
(`something went wrong on the server (reference 1a2b3c4d)`); the same reference is in the
gateway's log line with the real cause.
