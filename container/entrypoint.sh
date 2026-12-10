#!/bin/bash
# The Buddy container's start: make what has to exist (secrets, the services'
# database roles, configs, registrations), then hand over to supervisord, which
# runs the web server, the gateway, the homeserver and the enabled bridges.
#
# Everything that matters is in the database (BUDDY_DATABASE_URL: Supabase),
# not in this container: secrets, Synapse's signing key and every service's
# data. /data holds only Synapse's uploaded media and the bridges' configs
# (which are rebuilt when missing). Starting again changes nothing a person's
# accounts depend on.
set -euo pipefail
. /opt/buddy/lib/common.sh
. /opt/buddy/lib/postgres.sh
. /opt/buddy/lib/synapse.sh
. /opt/buddy/lib/bridges.sh

[ "$(id -u)" = 0 ] || die "start the container as root: it drops privileges for each service itself"
mkdir -p "$DATA/gateway" "$RUN"; install -d -m 700 "$SECRETS"
db_require

# The homeserver's name is part of every Matrix id it makes: it can never change.
# The database remembers it, so a different name is refused even on a new disk.
# Not set: keep the name this database already has (before the rename the default was aseman.local).
if [ -z "${BUDDY_SERVER_NAME:-}" ] && SERVER_NAME="$(kv_get server_name 2>/dev/null)" && [ -n "$SERVER_NAME" ]; then
  log "BUDDY_SERVER_NAME is not set: keeping this database's server name '$SERVER_NAME'"
else
  SERVER_NAME="${BUDDY_SERVER_NAME:-buddy.local}"
fi
printf '%s' "$SERVER_NAME" | grep -Eq '^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$' || die "BUDDY_SERVER_NAME must be a lowercase host name (letters, digits, dots, dashes): got '$SERVER_NAME'"
if [ -s "$DATA/server_name" ]; then   # from before the database moved
  OLD_NAME="$(kv_set server_name < "$DATA/server_name")" || die "could not reach the database (the reason is above)"
else
  OLD_NAME="$(printf '%s' "$SERVER_NAME" | kv_set server_name)" || die "could not reach the database (the reason is above)"
fi
if [ "$OLD_NAME" != "$SERVER_NAME" ]; then
  die "this database was made for the server name '$OLD_NAME', not '$SERVER_NAME'. A homeserver's name cannot change; use the old one, or a new database."
fi

PORT="${PORT:-80}"
case "$PORT" in ''|*[!0-9]*) die "PORT must be a number: $PORT" ;; esac
export DECILLION_API_URL="${DECILLION_API_URL:-https://preview.decillionai.com}"

GATEWAY_AS_TOKEN="$(secret gateway_as_token)"; GATEWAY_HS_TOKEN="$(secret gateway_hs_token)"
DOUBLEPUPPET_AS_TOKEN="$(secret doublepuppet_as_token)"; DOUBLEPUPPET_HS_TOKEN="$(secret doublepuppet_hs_token)"
SESSION_SECRET="$(secret session_secret)"

# A name that is no bridge is almost certainly a typo: say so.
for want in ${BUDDY_BRIDGES//,/ }; do
  [ "$want" = all ] && continue
  platforms | jq -e --arg id "$want" 'any(.[]; .id==$id)' >/dev/null || log "BUDDY_BRIDGES names '$want', which is not a bridge this version knows ($(platforms | jq -r '[.[].id] | join(", ")'))"
done

# ── the database, the homeserver, and the bridges that were asked for ─────────
# Which bridges will run is decided first, so that only they get a database role.
READY=""
for id in $(platforms | jq -r '.[].id'); do
  bridge_ready "$id" && READY="$READY $id"
done
SERVICES="synapse gateway"
for id in $READY; do SERVICES="$SERVICES mautrix_$id"; done
db_setup $SERVICES

synapse_setup
write_gateway_registrations

# A registration of a bridge that is no longer enabled must not stay loaded.
rm -f "$APPSERVICES"/bridge-*.yaml
for id in $READY; do
  configure_bridge "$id" || continue
done
write_bridges_json
write_homeserver

# ── the gateway ──────────────────────────────────────────────────────────────
umask 077
cat > "$RUN/gateway.env" <<ENV
BUDDY_SERVER_NAME=$SERVER_NAME
BUDDY_AS_TOKEN=$GATEWAY_AS_TOKEN
BUDDY_SESSION_SECRET=$SESSION_SECRET
BUDDY_MATRIX_URL=http://127.0.0.1:8008
BUDDY_GATEWAY_ADDR=127.0.0.1:8480
BUDDY_DATA_DIR=$DATA/gateway
BUDDY_GATEWAY_DATABASE_URL=$(pg_uri gateway)
BUDDY_BRIDGES_FILE=$RUN/bridges.json
DECILLION_API_URL=$DECILLION_API_URL
BUDDY_ALLOWED_ACCOUNTS=${BUDDY_ALLOWED_ACCOUNTS:-}
ENV
# Selling credits through a Bale bot (docs/bale-payments.md). Optional: with none of these set the gateway
# does not offer it. %q quotes each value, because run.sh sources this file and a token may hold characters
# the shell would read.
for v in BUDDY_BALE_BOT_TOKEN BUDDY_BALE_PAY_TOKEN BUDDY_BALE_API_URL BUDDY_BALE_DECILLION_API_KEY \
         BUDDY_BALE_GIFT_CARD_CODES BUDDY_BALE_TOMAN_PER_CREDIT BUDDY_BALE_PACK_CREDITS; do
  printf '%s=%q\n' "$v" "${!v:-}" >> "$RUN/gateway.env"
done
chown buddy:buddy "$RUN/gateway.env" "$DATA/gateway"
umask 022
# From here the administrator's login is not needed, and supervisord's children inherit
# this shell's environment: none of them may hold it. Each has its own role, in its own file or config.
unset BUDDY_DATABASE_URL DATABASE_URL DB_JSON
# Likewise the payment secrets: they are the gateway's alone (it reads them from gateway.env).
unset BUDDY_BALE_BOT_TOKEN BUDDY_BALE_PAY_TOKEN BUDDY_BALE_DECILLION_API_KEY BUDDY_BALE_GIFT_CARD_CODES

# ── the web server ───────────────────────────────────────────────────────────
sed -i -E "s/^([[:space:]]*)listen [0-9]+;/\1listen ${PORT};/" /etc/nginx/http.d/default.conf   # whatever port it had
/usr/local/bin/buddy-render-api-conf
cat /opt/buddy/nginx/messenger.conf >> /etc/nginx/buddy-api.conf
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
  prog synapse 20 "/opt/buddy/run.sh synapse"
  for id in $BRIDGES_ENABLED; do prog "bridge-$id" 30 "/opt/buddy/run.sh bridge $id"; done
  prog gateway 40 "/opt/buddy/run.sh gateway"
  prog nginx 50 "/opt/buddy/run.sh nginx"
} > "$RUN/supervisord.conf"

log "server name: $SERVER_NAME; bridges:${BRIDGES_ENABLED:- none}; database: ok"
exec supervisord -c "$RUN/supervisord.conf"
