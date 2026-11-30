#!/bin/bash
# The Aseman container's start: make what has to exist (secrets, databases,
# configs, registrations), then hand over to supervisord, which runs the web
# server, the gateway, the homeserver, the database and the enabled bridges.
#
# Everything is derived from the environment and kept in the /data volume, so
# starting again changes nothing that a person's accounts depend on.
set -euo pipefail
. /opt/aseman/lib/common.sh
. /opt/aseman/lib/postgres.sh
. /opt/aseman/lib/synapse.sh
. /opt/aseman/lib/bridges.sh

[ "$(id -u)" = 0 ] || die "start the container as root: it drops privileges for each service itself"
mkdir -p "$DATA/secrets" "$DATA/gateway" "$RUN"; chmod 700 "$DATA/secrets"

# The homeserver's name is part of every Matrix id it makes: it can never change.
SERVER_NAME="${ASEMAN_SERVER_NAME:-aseman.local}"
printf '%s' "$SERVER_NAME" | grep -Eq '^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$' || die "ASEMAN_SERVER_NAME must be a lowercase host name (letters, digits, dots, dashes): got '$SERVER_NAME'"
if [ -s "$DATA/server_name" ] && [ "$(cat "$DATA/server_name")" != "$SERVER_NAME" ]; then
  die "this volume was made for the server name '$(cat "$DATA/server_name")', not '$SERVER_NAME'. A homeserver's name cannot change; use the old one, or a new volume."
fi
printf '%s' "$SERVER_NAME" > "$DATA/server_name"

PORT="${PORT:-80}"
case "$PORT" in ''|*[!0-9]*) die "PORT must be a number: $PORT" ;; esac
export DECILLION_API_URL="${DECILLION_API_URL:-https://preview.decillionai.com}"

GATEWAY_AS_TOKEN="$(secret gateway_as_token)"; GATEWAY_HS_TOKEN="$(secret gateway_hs_token)"
DOUBLEPUPPET_AS_TOKEN="$(secret doublepuppet_as_token)"; DOUBLEPUPPET_HS_TOKEN="$(secret doublepuppet_hs_token)"
SESSION_SECRET="$(secret session_secret)"

# A name that is no bridge is almost certainly a typo: say so.
for want in ${ASEMAN_BRIDGES//,/ }; do
  [ "$want" = all ] && continue
  platforms | jq -e --arg id "$want" 'any(.[]; .id==$id)' >/dev/null || log "ASEMAN_BRIDGES names '$want', which is not a bridge this version knows ($(platforms | jq -r '[.[].id] | join(", ")'))"
done

# ── the database, the homeserver, and the bridges that were asked for ─────────
postgres_setup
synapse_setup
write_gateway_registrations

# A registration of a bridge that is no longer enabled must not stay loaded.
rm -f "$APPSERVICES"/bridge-*.yaml
DBS=" synapse"
for id in $(platforms | jq -r '.[].id'); do
  is_enabled "$id" || continue
  if ! built_in "$id"; then
    log "$id is enabled but this image does not contain it (build with BRIDGES including $id)"
    continue
  fi
  configure_bridge "$id" || continue
done
postgres_databases $DBS
write_bridges_json
write_homeserver

# ── the gateway ──────────────────────────────────────────────────────────────
umask 077
cat > "$RUN/gateway.env" <<ENV
ASEMAN_SERVER_NAME=$SERVER_NAME
ASEMAN_AS_TOKEN=$GATEWAY_AS_TOKEN
ASEMAN_SESSION_SECRET=$SESSION_SECRET
ASEMAN_MATRIX_URL=http://127.0.0.1:8008
ASEMAN_GATEWAY_ADDR=127.0.0.1:8480
ASEMAN_DATA_DIR=$DATA/gateway
ASEMAN_BRIDGES_FILE=$RUN/bridges.json
DECILLION_API_URL=$DECILLION_API_URL
ASEMAN_ALLOWED_ACCOUNTS=${ASEMAN_ALLOWED_ACCOUNTS:-}
ENV
chown aseman:aseman "$RUN/gateway.env" "$DATA/gateway"
umask 022
if [ "$PG_BUNDLED" = 1 ]; then rm -f "$RUN/pg-external"; else : > "$RUN/pg-external"; fi

# ── the web server ───────────────────────────────────────────────────────────
sed -i -E "s/^([[:space:]]*)listen [0-9]+;/\1listen ${PORT};/" /etc/nginx/http.d/default.conf   # whatever port it had
/usr/local/bin/aseman-render-api-conf
cat /opt/aseman/nginx/messenger.conf >> /etc/nginx/aseman-api.conf
nginx -t >/dev/null 2>&1 || { nginx -t; die "the web server's config is not valid"; }

# ── supervisor ───────────────────────────────────────────────────────────────
{
  cat <<SUP
[supervisord]
nodaemon=true
user=root
logfile=/dev/null
logfile_maxbytes=0
pidfile=/run/supervisord.pid

SUP
  prog() { # prog NAME PRIORITY COMMAND
    cat <<SUP
[program:$1]
command=$3
priority=$2
autorestart=true
startsecs=3
startretries=10
stopasgroup=true
killasgroup=true
stopwaitsecs=20
stdout_logfile=/dev/fd/1
stdout_logfile_maxbytes=0
redirect_stderr=true

SUP
  }
  if [ "$PG_BUNDLED" = 1 ]; then prog postgres 10 "/opt/aseman/run.sh postgres"; fi
  prog synapse 20 "/opt/aseman/run.sh synapse"
  for id in $BRIDGES_ENABLED; do prog "bridge-$id" 30 "/opt/aseman/run.sh bridge $id"; done
  prog gateway 40 "/opt/aseman/run.sh gateway"
  prog nginx 50 "/opt/aseman/run.sh nginx"
} > "$RUN/supervisord.conf"

log "server name: $SERVER_NAME; bridges:${BRIDGES_ENABLED:- none}"
exec supervisord -c "$RUN/supervisord.conf"
