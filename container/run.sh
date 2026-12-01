#!/bin/bash
# Starts one service as its own unprivileged user, once what it needs is up.
# supervisord runs this (see entrypoint.sh); it restarts the service if it exits.
set -euo pipefail
. /opt/aseman/lib/common.sh

svc="$1"; shift || true
synapse_up() { curl -sf --max-time 2 http://127.0.0.1:8008/_matrix/client/versions; }

case "$svc" in
  synapse)
    exec su-exec synapse synapse_homeserver -c "$DATA/synapse/homeserver.yaml"
    ;;
  bridge)
    id="$1"
    wait_for synapse synapse_up
    bin="$(platform_field "$id" bin)"
    exec su-exec mautrix "/opt/bridges/bin/$bin" -c "$DATA/bridges/$id/config.yaml"
    ;;
  gateway)
    wait_for synapse synapse_up
    set -a; . "$RUN/gateway.env"; set +a
    exec su-exec aseman /usr/local/bin/aseman-gateway
    ;;
  nginx)
    exec nginx -g 'daemon off;'
    ;;
  *) echo "unknown service $svc" >&2; exit 2 ;;
esac
