#
# Aseman: ONE container that serves the Flutter client and hosts the messenger
# stack behind it (Synapse, the mautrix bridges and the gateway that gives the
# client one unified API over all of them). It holds no database: everything the
# stack stores is in the PostgreSQL named by ASEMAN_DATABASE_URL (Supabase).
#
#   docker build -t aseman .                       # context: the repository root
#   docker run -p 3000:80 -v aseman-data:/data \
#     -e ASEMAN_DATABASE_URL='postgresql://postgres.<ref>:<password>@aws-0-<region>.pooler.supabase.com:5432/postgres' \
#     -e ASEMAN_SERVER_NAME=chat.example.com \
#     -e ASEMAN_BRIDGES=telegram,whatsapp aseman
#
# See docs/messenger-container.md. The bridges are AGPL-3.0: see container/NOTICE.md.

ARG FLUTTER_IMAGE=mirror-docker.runflare.com/cirruslabs/flutter:3.44.0
ARG ALPINE=3.24

# ── 1. the Flutter web client ─────────────────────────────────────────────────
FROM ${FLUTTER_IMAGE} AS web
RUN --mount=type=secret,id=extra_ca,required=false \
    if [ -s /run/secrets/extra_ca ]; then \
      cp /run/secrets/extra_ca /usr/local/share/ca-certificates/extra_ca.crt && update-ca-certificates; \
    fi
WORKDIR /src
COPY app/pubspec.yaml app/pubspec.lock* ./
COPY app/packages ./packages

ENV PUB_HOSTED_URL=https://mirror-flutter.runflare.com
ENV FLUTTER_STORAGE_BASE_URL=https://mirror-gcs.runflare.com

RUN flutter config --no-analytics >/dev/null && flutter pub get
COPY app/ .
ARG DEVELOPER_API_BASE=""
ARG DECILLION_PLATFORM=""
ARG WEB_RENDERER=canvaskit
RUN if [ "$WEB_RENDERER" = "wasm" ]; then WASM="--wasm"; else WASM=""; fi; \
    flutter build web --release $WASM --no-web-resources-cdn --tree-shake-icons \
      --dart-define=API_BASE_URL=same-origin \
      --dart-define=DEVELOPER_API_BASE=${DEVELOPER_API_BASE} \
      --dart-define=DECILLION_PLATFORM=${DECILLION_PLATFORM}

# ── 2. the gateway ────────────────────────────────────────────────────────────
FROM docker.arvancloud.ir/golang:1-alpine${ALPINE} AS gateway
WORKDIR /src
COPY gateway/ .
# The tests that need a homeserver skip themselves here; the rest must pass.
RUN CGO_ENABLED=0 go test ./... \
 && CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o /out/aseman-gateway ./cmd/aseman-gateway \
 && /out/aseman-gateway platforms > /out/platforms.json

# ── 3. the bridges ────────────────────────────────────────────────────────────
FROM docker.arvancloud.ir/golang:1-alpine${ALPINE} AS bridges
RUN apk add --no-cache git ca-certificates build-base olm-dev jq
COPY --from=gateway /out/platforms.json /platforms.json
COPY container/build-bridges.sh /build-bridges.sh
# Which bridges this image contains. Which of them run is chosen at start
# (ASEMAN_BRIDGES). Build more by naming them: --build-arg BRIDGES="… irc zulip".
# Experimental ones (gvoice, bluesky, zulip, irc) are left out by default.
ARG BRIDGES="whatsapp telegram signal facebook instagram gmessages discord slack twitter linkedin"
RUN /build-bridges.sh ${BRIDGES}

# ── 4. the container ──────────────────────────────────────────────────────────
FROM docker.arvancloud.ir/alpine:${ALPINE}
# synapse is Alpine's own build of the homeserver (musl, the distribution's
# Python; it brings psycopg2), so there is nothing to compile for it. There is
# no PostgreSQL server here: the database is external (container/lib/postgres.sh).
RUN apk add --no-cache synapse nginx supervisor \
      ffmpeg olm su-exec yq-go jq bash curl openssl ca-certificates tzdata gettext-envsubst \
 && addgroup -S mautrix && adduser -S -D -G mautrix -h /data/bridges -s /sbin/nologin mautrix \
 && addgroup -S aseman  && adduser -S -D -G aseman  -h /data/gateway -s /sbin/nologin aseman \
 && sed -i 's|^\(\s*error_log\s\+\).*|\1/dev/stderr warn;|; s|^\(\s*access_log\s\+\).*|\1/dev/stdout;|' /etc/nginx/nginx.conf \
 && rm -f /etc/nginx/http.d/default.conf

COPY --from=bridges /out/bin/ /opt/bridges/bin/
COPY --from=bridges /out/share/ /opt/bridges/share/
COPY --from=gateway /out/aseman-gateway /usr/local/bin/aseman-gateway
COPY --from=gateway /out/platforms.json /opt/aseman/platforms.json
COPY container/lib /opt/aseman/lib
COPY container/nginx /opt/aseman/nginx
COPY container/run.sh container/entrypoint.sh /opt/aseman/
COPY container/NOTICE.md /usr/share/doc/aseman/NOTICE.md

# The web server: the app's own config, its API proxy, and the built client.
COPY app/deploy/nginx.conf /etc/nginx/http.d/default.conf
COPY app/deploy/api.local.conf /etc/nginx/aseman-api.local.conf
COPY app/deploy/api.decillion.conf.template /etc/nginx/aseman-api.decillion.template
COPY app/deploy/render-api-conf.sh /usr/local/bin/aseman-render-api-conf
COPY --from=web /src/build/web /usr/share/nginx/html
RUN chmod 755 /opt/aseman/entrypoint.sh /opt/aseman/run.sh /usr/local/bin/aseman-render-api-conf

ENV PORT=80 ASEMAN_DATA=/data ASEMAN_BRIDGES=""
VOLUME /data
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s --retries=3 \
  CMD wget -q -O /dev/null "http://127.0.0.1:${PORT}/_aseman/v1/health" || exit 1
STOPSIGNAL SIGTERM
ENTRYPOINT ["/opt/aseman/entrypoint.sh"]
