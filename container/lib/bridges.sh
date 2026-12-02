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

# The most connections one bridge may hold. A bridge's default is 5 to 20; ten of
# them would fill what a shared database allows.
BRIDGE_DB_CONNS=4

# sync_whole_chat_list ID CFG makes a bridge create a room for every chat the person has on the
# network when they log in, not just the newest few. The Chats tab is made of those rooms, so a
# chat the bridge never made a room for would never be listed.
#
# Each bridge decides this with its own setting and its own meaning of "no limit" (read from
# each bridge's example-config.yaml at the pinned release):
#
#   telegram   sync.update_limit / create_limit / login_sync_limit   -1 = no limit (defaults 100/15/15)
#   whatsapp   history_sync.max_initial_conversations                -1 = all of the history sync (default)
#   slack      backfill.conversation_count                           -1 = every chat of the workspace (default)
#   gmessages  initial_chat_sync_count                               a count (default 25)
#   gvoice     initial_thread_sync_count                             -1 = all (default 20)
#   twitter    conversation_sync_limit                               -1 = no limit (default 20)
#   linkedin   sync.update_limit / create_limit                      0 = no limit (default 0/10)
#   facebook, instagram  thread_backfill.batch_count                 -1 = every page (facebook default -1, instagram default 0 = off)
#   discord (legacy)     bridge.startup_private_channel_create_limit a count (default 5)
#
# Where a bridge takes no "unlimited" value (gmessages, discord) the count is ASEMAN_SYNC_CHATS
# (default 5000), more than any real account holds. Bluesky, Zulip and IRC have no such
# setting: they bridge every conversation they see. Settings go through yq one at a time and only
# for the bridge's own network, so another bridge's config is never touched.
SYNC_CHATS="${ASEMAN_SYNC_CHATS:-5000}"

sync_whole_chat_list() {
  local id="$1" cfg="$2"
  case "$id" in
    telegram)
      yq -i '.network.sync.update_limit = -1 | .network.sync.create_limit = -1 | .network.sync.login_sync_limit = -1 | .network.sync.direct_chats = true' "$cfg" ;;
    whatsapp)
      yq -i '.network.history_sync.max_initial_conversations = -1' "$cfg" ;;
    slack)
      yq -i '.network.backfill.conversation_count = -1' "$cfg" ;;
    gmessages)
      N="$SYNC_CHATS" yq -i '.network.initial_chat_sync_count = (strenv(N) | tonumber)' "$cfg" ;;
    gvoice)
      yq -i '.network.initial_thread_sync_count = -1' "$cfg" ;;
    twitter)
      yq -i '.network.conversation_sync_limit = -1' "$cfg" ;;
    linkedin)
      yq -i '.network.sync.update_limit = 0 | .network.sync.create_limit = 0' "$cfg" ;;
    facebook|instagram)
      yq -i '.network.thread_backfill.batch_count = -1' "$cfg" ;;
    discord)
      N="$SYNC_CHATS" yq -i '.bridge.startup_private_channel_create_limit = (strenv(N) | tonumber)' "$cfg" ;;
  esac
}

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
        .database.max_idle_conns = 2 |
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
        .appservice.database.max_idle_conns = 2 |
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
  sync_whole_chat_list "$id" "$cfg"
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
