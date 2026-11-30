Responses captured from the real mautrix bridges (built at the tags pinned in the gateway's platform
table) running in the Aseman container, with `login/start/<flow>` and `whoami` called as the gateway
does. They are what `Mega` and `stepOf` are tested against, so a bridge change that the parser cannot
read shows up as a failing test. Only an ephemeral WhatsApp QR token was scrubbed.
`telegram/start.qr.json` is empty on purpose: that bridge answers a QR start with nothing when it
cannot reach Telegram (the sandbox's test API id is not real); the gateway must report it, not crash.
