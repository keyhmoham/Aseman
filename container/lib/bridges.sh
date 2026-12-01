# The bridges. Each one is configured the way its own docs say (generate a
# config, set the homeserver, database and secrets, generate the registration,
# let Synapse load it), but without a person doing it, and with these rules:
#
#   - it listens on loopback only;
#   - it has its own database role and schema, and can see nothing else in the
#     shared database (see postgres.sh);
#   - nobody is a bridge admin, and only this server's people may use it;
#   - its provisioning API answers only to its own shared secret (never to a
#     Matrix access token): that secret is known to the gateway alone;
#   - end-to-bridge encryption is off: the gateway reads and writes plain rooms.

BRIDGES_ENABLED=""

# bridge_ready ID says whether a bridge can start, and logs why not. It is
# checked before the database is set up, so that only bridges that will run get
# a role and a schema.
bridge_ready() {
  local id="$1" req missing=""
  is_enabled "$id" || return 1
  if ! built_in "$id"; then
    log "$id is enabled but this image does not contain it (build with BRIDGES including $id)"
    return 1
  fi
  # Settings the person must give for this network.
  for req in $(platform_field "$id" 'requires[]'); do
    [ -n "${!req:-}" ] || missing="$missing $req"
  done
  if [ -n "$missing" ]; then
    log "$id is enabled but not started: set$missing"
    return 1
  fi
  return 0
}

# The most connections one bridge may hold: upstream's own default (5 open, 1 idle), not less, since a
# bridge that opens a transaction inside another can stall on a pool that is too small.
BRIDGE_DB_CONNS=5

configure_bridge() {
  local id="$1" bin port protocol dir cfg db prov
  bin="$(platform_field "$id" bin)"; port="$(platform_field "$id" port)"; protocol="$(platform_field "$id" protocol)"
  dir="$DATA/bridges/$id"; cfg="$dir/config.yaml"; db="mautrix_$id"
  prov="$(secret "prov_$id")"
  install -d -o mautrix -g mautrix -m 750 "$dir"

  if [ ! -s "$cfg" ]; then
    log "$id: making its config"
    if [ "$protocol" = discord-legacy ]; then
      # A legacy bridge has no -e: it starts from the example config shipped with it.
      install -o mautrix -g mautrix -m 600 "/opt/bridges/share/$id/example-config.yaml" "$cfg" 2>/dev/null \
        || { log "$id: its example config is missing from this image"; return 1; }
    else
      su-exec mautrix "/opt/bridges/bin/$bin" -c "$cfg" -e >/dev/null 2>&1 || { log "$id: it could not make a config"; return 1; }
    fi
  fi

  # Passed to yq for one command each, never exported: supervisord's children
  # would inherit them, and each service must hold only its own database login.
  local db_uri; db_uri="$(pg_uri "$db")"
  local conns="$BRIDGE_DB_CONNS"
  case "$protocol" in
    megabridge)
      SERVER_NAME="$SERVER_NAME" PORT_B="$port" DB_URI="$db_uri" PROV="$prov" DP_TOKEN="$DOUBLEPUPPET_AS_TOKEN" CONNS="$conns" yq -i '
        .homeserver.address = "http://127.0.0.1:8008" |
        .homeserver.domain = strenv(SERVER_NAME) |
        .appservice.address = "http://127.0.0.1:" + strenv(PORT_B) |
        .appservice.hostname = "127.0.0.1" |
        .appservice.port = (strenv(PORT_B) | tonumber) |
        .database.type = "postgres" |
        .database.uri = strenv(DB_URI) |
        .database.max_open_conns = (strenv(CONNS) | tonumber) |
        .database.max_idle_conns = 1 |
        .bridge.permissions = {strenv(SERVER_NAME): "user"} |
        .provisioning.shared_secret = strenv(PROV) |
        .provisioning.allow_matrix_auth = false |
        .provisioning.debug_endpoints = false |
        .double_puppet.secrets = {strenv(SERVER_NAME): ("as_token:" + strenv(DP_TOKEN))} |
        .encryption.allow = false | .encryption.default = false | .encryption.require = false |
        .matrix.message_status_events = true |
        .bridge.bridge_matrix_leave = true |
        .logging.min_level = "info" |
        .logging.writers = [{"type": "stdout", "format": "json"}]
      ' "$cfg"
      ;;
    discord-legacy)
      SERVER_NAME="$SERVER_NAME" PORT_B="$port" DB_URI="$db_uri" PROV="$prov" DP_TOKEN="$DOUBLEPUPPET_AS_TOKEN" CONNS="$conns" yq -i '
        .homeserver.address = "http://127.0.0.1:8008" |
        .homeserver.domain = strenv(SERVER_NAME) |
        .appservice.address = "http://127.0.0.1:" + strenv(PORT_B) |
        .appservice.hostname = "127.0.0.1" |
        .appservice.port = (strenv(PORT_B) | tonumber) |
        .appservice.database.type = "postgres" |
        .appservice.database.uri = strenv(DB_URI) |
        .appservice.database.max_open_conns = (strenv(CONNS) | tonumber) |
        .appservice.database.max_idle_conns = 1 |
        .bridge.permissions = {strenv(SERVER_NAME): "user"} |
        .bridge.provisioning.prefix = "/_matrix/provision" |
        .bridge.provisioning.shared_secret = strenv(PROV) |
        .bridge.login_shared_secret_map = {strenv(SERVER_NAME): ("as_token:" + strenv(DP_TOKEN))} |
        .bridge.encryption.allow = false | .bridge.encryption.default = false | .bridge.encryption.require = false |
        .logging.min_level = "info" |
        .logging.writers = [{"type": "stdout", "format": "json"}]
      ' "$cfg"
      ;;
    *) log "$id: unknown protocol $protocol"; return 1 ;;
  esac
  # Network-specific settings the person provides.
  if [ "$id" = telegram ]; then
    TG_ID="$ASEMAN_TELEGRAM_API_ID" TG_HASH="$ASEMAN_TELEGRAM_API_HASH" yq -i '.network.api_id = (strenv(TG_ID) | tonumber) | .network.api_hash = strenv(TG_HASH)' "$cfg"
  fi
  chown mautrix:mautrix "$cfg"; chmod 600 "$cfg"

  # The registration is made from the config (so it always matches it) and
  # handed to Synapse. The bridge rewrites its config on start but keeps every
  # value set here.
  su-exec mautrix "/opt/bridges/bin/$bin" -g -c "$cfg" -r "$dir/registration.yaml" >/dev/null 2>&1 || { log "$id: it could not make its registration"; return 1; }
  install_registration "$dir/registration.yaml" "bridge-$id"
  BRIDGES_ENABLED="$BRIDGES_ENABLED $id"
  return 0
}

# write_bridges_json tells the gateway which bridges to talk to, and with what
# secret. It is readable by the gateway's user alone.
write_bridges_json() {
  local id port protocol first=1
  {
    echo "["
    for id in $BRIDGES_ENABLED; do
      port="$(platform_field "$id" port)"; protocol="$(platform_field "$id" protocol)"
      [ $first = 1 ] || echo ","
      first=0
      printf '  {"platform": "%s", "url": "http://127.0.0.1:%s", "secret": "%s", "protocol": "%s"}' "$id" "$port" "$(secret "prov_$id")" "$protocol"
    done
    echo
    echo "]"
  } > "$RUN/bridges.json"
  chown aseman:aseman "$RUN/bridges.json"; chmod 600 "$RUN/bridges.json"
}
