# The homeserver. It is the conversations' store and nothing else: it listens
# on loopback only, has no federation, no registration, no presence and no URL
# previews, and nobody but the gateway (an appservice) ever talks to it.

SYN="$DATA/synapse"
APPSERVICES="$SYN/appservices"

synapse_setup() {
  install -d -o synapse -g synapse -m 750 "$SYN" "$APPSERVICES" "$SYN/media"
  if [ ! -s "$SYN/signing.key" ]; then
    log "making the homeserver's signing key"
    su-exec synapse generate_signing_key -o "$SYN/signing.key"
  fi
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
macaroon_secret_key: "$(secret macaroon_secret_key)"
form_secret: "$(secret form_secret)"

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

database:
  name: psycopg2
  args:
    user: "$PG_USER"
    password: "$PG_PASS"
    database: synapse
    host: "$PG_HOST"
    port: $PG_PORT
    cp_min: 2
    cp_max: 6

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
