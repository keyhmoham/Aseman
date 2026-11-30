# Notices

This image contains software under several licences. This file is the place
the image points to for the ones that ask for it.

## The mautrix bridges: GNU Affero General Public License v3

The messenger bridges (mautrix-whatsapp, -telegram, -signal, -meta,
-instagram, -gmessages, -discord, -slack, -twitter, -linkedin, and any of
-gvoice, -bluesky, -zulip, -irc added at build time) are © Tulir Asokan and
contributors, licensed under the **GNU AGPL-3.0**. Their licence texts are in
each project's repository; some carry additional exceptions (see
`LICENSE.exceptions` there).

They are shipped **unmodified**, built from the exact versions below, with the
upstream Go build (libolm via cgo; Signal also builds libsignal from Rust, as
upstream's own Dockerfile does). The Aseman gateway talks to them only through
their documented provisioning API and the Matrix protocol, as a separate
program.

The AGPL gives everyone who can use a bridge over a network the right to its
source. The source of each bridge as built here is the tagged release of its
repository on GitHub (https://github.com/mautrix/<name>) named by
`aseman-gateway platforms`, run inside this image:

    docker run --rm --entrypoint aseman-gateway <image> platforms

The table lists each bridge's repository and the tag, or commit, it was built
from. If you change a bridge, the licence requires you to offer its changed
source to the people who use it.

## Synapse: AGPL-3.0

The homeserver is Alpine Linux's build of Element's Synapse, licensed under the
AGPL-3.0. Its source is that of the Alpine package (`apk info synapse`) and
https://github.com/element-hq/synapse. It is not modified.

## Others

Alpine Linux and its packages (nginx, PostgreSQL, supervisor, ffmpeg, libolm,
jq, yq, curl) carry their own licences, shipped with their packages under
`/usr/share/licenses` and `/usr/share/doc`. The Flutter framework is BSD-3.
The Aseman gateway and client are those of this repository.

This notice is an engineering aid, not legal advice.
