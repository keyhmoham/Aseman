# Upgrading a deployment from Aseman to Buddy

The project was renamed. A running deployment keeps working without changes:

- **Environment variables.** Every `ASEMAN_*` variable (`ASEMAN_DATABASE_URL`,
  `ASEMAN_SERVER_NAME`, `ASEMAN_BALE_*`, …) is still read; it is copied to the
  `BUDDY_*` name unless that one is set. The log says which ones it used.
  Rename them in the service settings when convenient. Without this the Bale
  payment button disappears from the wallet, because the gateway no longer sees
  its tokens.
- **Database.** The `aseman` schema (secrets, the homeserver name) and the
  `aseman_*` roles are renamed to `buddy` / `buddy_*` on the first start. If both
  names already exist (a first start of the new version on a fresh database came
  first) nothing is overwritten and the log says so; the old secrets are then
  not used, and the old schema has to be merged by hand.
- **Server name.** If `BUDDY_SERVER_NAME` is not set, the name the database
  already has is kept (the old default was `aseman.local`).
- **Sessions and local storage.** Sessions signed under the old name stop
  working and browser storage keys changed (`buddy.*`): people sign in again.
- **Routes.** The gateway is under `/_buddy/v1`.
