# Buying credits with Bale (پرداخت بازو)

The Aseman gateway can sell Decillion credits through a **Bale bot's payment
service** and credit the buyer's Decillion wallet from **gift cards**. It is the
same approach as Quyi's ZarinPal checkout (`quyi_custom/server`), moved into
Aseman's own gateway so there is no extra server.

It is **off** until you set the `ASEMAN_BALE_*` variables below.

```
 Aseman app            gateway (this repo)                    Bale                    Decillion node
 ──────────            ───────────────────                    ────                    ──────────────
 pick a pack ─POST /payments/bale/checkout {pack_id}─▶
                        price the pack (server-side)
 ◀─ code + https://ble.ir/<bot>?start=CODE ─
 open the link ───────────────────────────────────────▶ the bot receives "/start CODE"
                        ◀── getUpdates (long poll) ────
                        sendInvoice ───────────────────▶ invoice in the buyer's chat
 buyer pays with the Bale wallet
                        ◀── pre_checkout_query ────────  answered ok only for this invoice,
                        answerPreCheckoutQuery ───────▶  this buyer, this exact amount
                        ◀── successful_payment ────────
                        finance/giftcard_charge ───────────────────────────────────────▶ spend the gift card;
                          {code, user, amount, ref}                                        the buyer's wallet is credited
 poll GET /payments/bale/{id} → "credited"
```

* **The app never decides money.** It names a pack id; the server owns prices and
  credit amounts. `POST …/checkout` ignores any price in the body.
* **No webhook.** The gateway only *asks* Bale for updates (`getUpdates`, with the
  bot token). Nothing listens for Bale, so nobody can post a forged "payment
  succeeded". Every update it believes arrived over a connection it opened.
* **Credits come from gift cards**, exactly as in Quyi: an admin issues cards to
  the selling account (Finance → Gift cards, *Only this account*), and each paid
  purchase is spent from them with `finance/giftcard_charge`. One card is spent
  while it can pay the purchase, otherwise the purchase is split across cards.
  1 credit = 10,000 ledger units.
* **Exactly once.** The settlement plan is saved before each charge and every
  charge has a fixed `ref` (`bale:<payment id>:<n>`, ≤ 80 characters) that
  Decillion treats as idempotent. A crash, a redelivered update or two
  simultaneous confirmations never credit twice. (Tested, including a crash
  between the charge and the record.)
* **Nothing is lost.** If Decillion is down or the cards are empty *after* the
  buyer paid, the payment stays `paid`, an error is logged
  (`PAID BUT NOT FULLY CREDITED`), and a pass every minute credits it as soon as it can.
  A payment confirmation is never dropped: if the database fails while handling
  one, the gateway keeps retrying it.

## Set it up

1. **Bale bot.** Create the bot with `@botfather` in Bale. Its **API token** is
   `ASEMAN_BALE_BOT_TOKEN`. Use a bot **of its own** for payments (see *Operating*).
2. **Payment token.** Enable payments for the bot and take its **payment token**
   (توکن پرداخت بازو). It is `ASEMAN_BALE_PAY_TOKEN` and is sent with every invoice
   as `provider_token`.
   > The payment token is not enough on its own: every call to Bale is made with
   > the *bot's* token in the URL (`https://tapi.bale.ai/bot<token>/…`). You need both.
3. **Decillion account and key.** On the Decillion node, use the account that will
   sell credits (for example `aseman`). Create its API key at `/developers/keys`
   with Platform: **Write** → `ASEMAN_BALE_DECILLION_API_KEY`.
4. **Gift cards.** Ask a Decillion admin to issue gift cards with **Only this account**
   set to that account. Their `GC-…` codes go in `ASEMAN_BALE_GIFT_CARD_CODES`
   (comma-separated). The stock of credits you can sell is exactly what is left on them.
5. **Price.** `ASEMAN_BALE_TOMAN_PER_CREDIT` is what one credit costs in Toman.
   There is deliberately **no default**: a wrong default price loses money.
6. Start the gateway. The log says `bale payments are on` with the bot's username.

| variable | meaning |
|---|---|
| `ASEMAN_BALE_BOT_TOKEN` | **Required.** The bot's API token. Secret. |
| `ASEMAN_BALE_PAY_TOKEN` | **Required.** The bot's payment token (`provider_token`). Secret. |
| `ASEMAN_BALE_DECILLION_API_KEY` | **Required.** API key (`dk_live_…`, Platform: Write) of the account that owns the gift cards. Secret. |
| `ASEMAN_BALE_GIFT_CARD_CODES` | **Required.** `GC-…` codes issued to that account, comma-separated. Secret. |
| `ASEMAN_BALE_TOMAN_PER_CREDIT` | **Required.** Price of one credit, in Toman (1 – 10,000,000). |
| `ASEMAN_BALE_PACK_CREDITS` | Packs on sale, in whole credits. Default `500,1000,2500,5000`. |
| `ASEMAN_BALE_API_URL` | Bale's Bot API. Default `https://tapi.bale.ai`. |

All unset: payments are off and the app is told so (`GET /payments/bale` → `enabled: false`).
**Any of the four secrets set but others missing: the gateway refuses to start** and
names everything missing, so a half-configured shop never runs silently.

In the container, the entrypoint writes these into the gateway's private env file and
removes the secrets from the environment of Synapse and the bridges.

## The gateway API

All under `/_aseman/v1`, with the usual gateway session (`Authorization: Bearer …`).
The account is **always the signed-in one**: a body cannot name another.

```http
GET /payments/bale
→ 200 { "enabled": true, "currency": "IRT", "bot": "aseman_pay_bot",
        "packs": [ { "id": "c500", "credits": 500, "price_toman": 500000 } ] }
   (enabled:false and no packs when payments are off)

POST /payments/bale/checkout   { "pack_id": "c500" }
→ 201 { "payment": { "id": "…", "status": "pending", "credits": 500, "price_toman": 500000,
                     "created_at": "…", "expires_at": "…" },
        "code": "ABCD-2345", "bot": "aseman_pay_bot",
        "bot_url":   "https://ble.ir/aseman_pay_bot",
        "start_url": "https://ble.ir/aseman_pay_bot?start=ABCD2345" }
   400 unknown_pack · 429 rate_limited · 503 payments_disabled | payments_starting

GET /payments/bale/{id}
→ 200 { "id": "…", "status": "pending|invoiced|paid|credited|expired", "credits": 500, … }
   404 not_found   (also for somebody else's payment)
```

Client flow: call `checkout`, open `start_url` (and show `code` as a fallback: the
buyer can send it to the bot as plain text), then poll `GET /payments/bale/{id}`
every few seconds until `credited` (or `expired`), then refresh the wallet.
Asking again for the same pack while one is open returns the same payment.

| status | meaning |
|---|---|
| `pending` | created; the buyer has not opened the bot with the code |
| `invoiced` | the bot sent an invoice; nothing paid yet |
| `paid` | Bale confirmed the money; the wallet is not (fully) credited yet |
| `credited` | every credit is in the wallet |
| `expired` | not paid within 30 minutes of the last step. The bot refuses to take money for it. (A confirmation that still arrives is honoured.) |

## Operating

Logs worth alerting on (they are all `ERROR`):

| message | what to do |
|---|---|
| `PAID BUT NOT FULLY CREDITED` | The gift cards cannot cover a paid purchase. Issue a **new** card, add its code to `ASEMAN_BALE_GIFT_CARD_CODES`, restart. The payment is credited by the next pass. (A card only shrinks, so a drained card is never refilled: a new card is a new code and a restart.) |
| `a gift card cannot be spent by this key` | A code is wrong, or issued to another account. |
| `DOUBLE PAYMENT` | The same invoice was paid twice. One credit was given; refund the other in Bale's panel (the charge id is in the log and in the payment's `last_error`). |
| `MONEY TAKEN FOR A DIFFERENT AMOUNT` / `…AN INVOICE THIS SERVER DOES NOT KNOW` | Money moved that cannot be matched to an invoice made here. Nothing was credited; handle it by hand. |
| `Bale refused ASEMAN_BALE_BOT_TOKEN` | The bot token is wrong (the payment token will not do). |
| `this bot has a webhook set` | Bale will not give `getUpdates` to a bot with a webhook. |

* **One gateway per bot token.** Updates go to whoever polls. A second deployment
  (or a webhook, or another program polling) on the same bot steals confirmations.
  Give production and any preview their own bots.
* **Restarts are safe**: records are in PostgreSQL (`gateway.bale_payments`);
  updates Bale redelivers are idempotent.
* **Buyers can pay for anybody**, as with Quyi: the code names the account that gets
  the credits. They cannot take anything from an account. Codes are 40-bit, valid 30 minutes,
  and a Bale account that sends many wrong codes is paused for 10 minutes.
* The gateway is a single instance (like the rest of its state); locks are in-process.

## What was and was not verified

Verified by running it (`go test ./internal/balepay ./internal/store ./internal/api ./internal/config`,
with PostgreSQL for the store): checkout, invoice, pre-checkout, confirmation and crediting;
double and late payments; wrong amounts; crash and outage recovery; split cards; restart;
that no secret appears in a log or error; and the real gateway binary end to end against
stand-ins for Bale and a Decillion node.

**Not verified against a real Bale.** Bale's own documentation (`docs.bale.ai`) could
not be read when this was written (it answered 503; the archived copy was blocked). The
Bot API shapes come from three independent open-source SDKs that agree with each other
and link to `docs.bale.ai` sections (`python-bale-bot` 2.5.0, `@erfanvahabpour/bale-bot-sdk`,
`balekit`). Before taking real money, **check these against Bale's documentation and run
one purchase end to end on a staging bot with Bale's test payment token**:

1. Invoice amounts are in **Rial** (the code sends `price_toman × 10`) and `successful_payment.currency` is `IRR`.
2. The deep link `https://ble.ir/<bot>?start=<code>` delivers `/start <code>`. If it does not, buyers send the code as text; both work.
3. A `pre_checkout_query` arrives for wallet payments (the gateway answers it if it does, and does not need it).
4. Bale's limits: the gateway sends titles ≤ 32 and descriptions ≤ 255 characters; it knows no minimum or maximum amount.
5. `getUpdates` honours `timeout` (if not, the gateway polls once a second).

`inquireTransaction` exists in the SDKs but its parameters differ between them, so the
gateway does not call it: it trusts `successful_payment` arriving over its own authenticated poll.

## In the app

The Wallet (profile menu → Wallet, and Settings → Wallet) shows a **Buy with Bale**
button next to **Add credits** when `GET /payments/bale` says `enabled` and lists packs;
on a server without Bale payments the button is simply absent. It opens
`BalePayPanel` (`app/lib/src/features/account/presentation/bale_pay_panel.dart`):

1. the person picks a pack (credits and toman price as the server listed them);
2. the app calls `POST /payments/bale/checkout {pack_id}` and opens `start_url` in Bale
   (only an `https` link is ever launched); the one-time code is shown and can be copied;
3. the app polls `GET /payments/bale/{id}` every 3 s, showing *open the bot* → *pay the
   invoice* → *payment received* → *credits added*, and reloads the wallet when
   the payment is `credited`. It stops at `credited` or `expired`.

Closing the panel does not cancel anything: a payment already made is credited by the
gateway whether or not the app is open.

The app tests (`app/test/features/account/bale_pay_test.dart`) run against a fake gateway;
nothing has been run against real Bale.
