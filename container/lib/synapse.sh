# The homeserver. It is the conversations' store and nothing else: it listens
# on loopback only, has no federation, no registration, no presence and no URL
# previews, and nobody but the gateway (an appservice) ever talks to it.
#
# Everything it stores is in the database (its own role and schema, "synapse"),
# except uploaded media, which are files in $SYN/media.

SYN="$DATA/synapse"
APPSERVICES="$SYN/appservices"

synapse_setup() {
  install -d -o synapse -g synapse -m 750 "$SYN" "$APPSERVICES" "$SYN/media"
  # The signing key is the homeserver's identity. It is kept in the database, so
  # that a redeploy does not make a new one (a volume from before the database
  # moved is read once).
  local key rc=0
  key="$(kv_get synapse_signing_key)" || rc=$?
  if [ "$rc" = 3 ]; then
    if [ -s "$SYN/signing.key" ]; then
      key="$(kv_set synapse_signing_key < "$SYN/signing.key")" || die "could not keep the signing key in the database"
    else
      log "making the homeserver's signing key"
      local tmp; tmp="$(mktemp -u)"
      su-exec synapse generate_signing_key -o "$tmp" || die "could not make the signing key"
      key="$(kv_set synapse_signing_key < "$tmp")" || { rm -f "$tmp"; die "could not keep the signing key in the database"; }
      rm -f "$tmp"
    fi
  elif [ "$rc" != 0 ]; then
    die "could not read the signing key from the database"
  fi
  ( umask 077; printf '%s\n' "$key" > "$SYN/signing.key" )
  chown synapse:synapse "$SYN/signing.key"; chmod 600 "$SYN/signing.key"
  cat > "$SYN/log.config" <<LOG
version: 1
formatters:
  plain: {format: '%(levelname)s synapse %(name)s: %(message)s'}
handlers:
  console: {class: logging.StreamHandler, formatter: plain, stream: ext://sys.stdout}
root: {level: WARNING, handlers: [console]}
disable_existing_loggers: false
LOG
  chown synapse:synapse "$SYN/log.config"
}

# register_appservice FILE: installs a registration for Synapse to load.
install_registration() {
  install -o synapse -g synapse -m 640 "$1" "$APPSERVICES/$2.yaml"
}

# write_gateway_registrations makes the gateway's appservice (the only thing
# that may act as the people it manages) and the shared double-puppet one that
# the bridges use to act as a person in their own chats.
write_gateway_registrations() {
  local esc; esc="$(yaml_regex_escape "$SERVER_NAME")"
  cat > "$RUN/gateway-registration.yaml" <<REG
id: aseman-gateway
# No url: the gateway reads with /sync as the people it manages and is never pushed to.
url:
as_token: $GATEWAY_AS_TOKEN
hs_token: $GATEWAY_HS_TOKEN
sender_localpart: aseman-gateway
rate_limited: false
namespaces:
  users:
    - regex: '@aseman_.*:$esc'
      exclusive: true
REG
  cat > "$RUN/doublepuppet-registration.yaml" <<REG
id: doublepuppet
url:
as_token: $DOUBLEPUPPET_AS_TOKEN
hs_token: $DOUBLEPUPPET_HS_TOKEN
sender_localpart: doublepuppet
rate_limited: false
namespaces:
  users:
    - regex: '@.*:$esc'
      exclusive: false
REG
  install_registration "$RUN/gateway-registration.yaml" aseman-gateway
  install_registration "$RUN/doublepuppet-registration.yaml" doublepuppet
}

# write_homeserver renders homeserver.yaml. It lists every registration found in
# the appservices directory, so call it after the bridges have been configured.
write_homeserver() {
  local macaroon form; macaroon="$(secret macaroon_secret_key)"; form="$(secret form_secret)"
  # The database. Supabase's collation is not C, which Synapse refuses unless it is told it may.
  local unsafe=false; [ "$(db_global unsafe_locale)" = true ] && unsafe=true
  local list="" f
  for f in "$APPSERVICES"/*.yaml; do
    [ -e "$f" ] && list="$list  - $f"$'\n'
  done
  cat > "$SYN/homeserver.yaml" <<YAML
server_name: "$SERVER_NAME"
pid_file: /run/synapse.pid
report_stats: false
suppress_key_server_warning: true
signing_key_path: "$SYN/signing.key"
log_config: "$SYN/log.config"
macaroon_secret_key: "$macaroon"
form_secret: "$form"

# Loopback only, client API only: the gateway is the one door, and it is a
# local process. There is no federation listener at all.
listeners:
  - port: 8008
    type: http
    bind_addresses: ['127.0.0.1']
    x_forwarded: false
    resources:
      - names: [client]
        compress: false

# Its role's search_path is its own schema (see postgres.sh). The pool is small
# on purpose: a shared database (Supabase) allows few connections in all.
database:
  name: psycopg2
  allow_unsafe_locale: $unsafe
  args:
    user: "$(db_field synapse user)"
    password: "$(db_field synapse password)"
    database: "$(db_global database)"
    host: "$(db_global host)"
    port: $(db_global port)
    sslmode: "$(db_global sslmode)"
    cp_min: 2
    cp_max: 6
    # A pooler or a firewall drops a quiet connection; notice it rather than wait for a query to fail.
    keepalives: 1
    keepalives_idle: 30
    keepalives_interval: 10
    keepalives_count: 5

media_store_path: "$SYN/media"
max_upload_size: 64M
# A remote contact's link must never make this server fetch an address of the
# attacker's choosing.
url_preview_enabled: false

enable_registration: false
allow_guest_access: false
federation_domain_whitelist: []
allow_public_rooms_over_federation: false
allow_public_rooms_without_auth: false
presence:
  enabled: false
trusted_key_servers: []

# One sync loop per person, so there is nothing for Synapse's two-minute
# cache of /sync answers to save, and a restarted gateway must see fresh data.
caches:
  sync_response_cache_duration: 0s

app_service_config_files:
${list:-  []}
YAML
  chown synapse:synapse "$SYN/homeserver.yaml"; chmod 640 "$SYN/homeserver.yaml"
}
