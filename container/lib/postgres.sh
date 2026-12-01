# The database: one external PostgreSQL, normally a Supabase project, holds
# everything Synapse, the gateway and every bridge store. There is no database
# server in this container.
#
#   ASEMAN_DATABASE_URL (or DATABASE_URL)  postgresql://user:password@host:5432/postgres
#
# Supabase: Connect → "Session pooler" (port 5432). Not "Direct connection"
# (IPv6 only: Render and most hosts cannot reach it) and not "Transaction pooler"
# (port 6543: no session state). The password must be percent-encoded.
#
# Supabase gives one database and no superuser, so each service gets its own
# role and schema in it (aseman-gateway dbsetup does that, see
# gateway/internal/dbsetup): synapse, gateway, mautrix_<bridge>. A service can
# only see its own schema.

GWBIN="${ASEMAN_GATEWAY_BIN:-/usr/local/bin/aseman-gateway}"

# db_require stops with a plain message when there is no database to use.
db_require() {
  [ -n "${ASEMAN_DATABASE_URL:-}${DATABASE_URL:-}" ] && return 0
  die "no database. Set ASEMAN_DATABASE_URL to the PostgreSQL connection string. Supabase: project → Connect → Session pooler (host aws-…pooler.supabase.com, port 5432, user postgres.<project ref>). In Render: the service's Environment tab."
}

# db_setup NAME... makes a role and a schema for each service (safe to repeat)
# and keeps how to reach them in DB_JSON. A database that is not up yet is
# waited for: on a compose start it comes up beside this container.
db_setup() {
  local i
  for i in 1 2 3 4 5 6; do
    if DB_JSON="$("$GWBIN" dbsetup "$@")"; then return 0; fi
    [ "$i" = 6 ] && break
    log "the database was not ready; trying again in 5 seconds ($i/6)"
    sleep 5
  done
  die "the database could not be set up (the reason is above)"
}

# db_field SERVICE FIELD prints a field of a service's connection (user, password, schema, uri, …).
db_field() { printf '%s' "$DB_JSON" | jq -r --arg s "$1" --arg f "$2" '.services[$s][$f]'; }

# db_global FIELD prints a field of the server (host, port, database, sslmode, unsafe_locale, collation).
db_global() { printf '%s' "$DB_JSON" | jq -r --arg f "$1" '.[$f]'; }

# pg_uri SERVICE prints the connection URI of a service.
pg_uri() { db_field "$1" uri; }

# Values that must outlive this container are kept in the database, readable by
# this script alone (not by any service): the secrets, Synapse's signing key and
# the server name.

# kv_get NAME prints a stored value; status 3: there is none.
kv_get() { "$GWBIN" kv get "$1"; }

# kv_set NAME prints the value now stored, taking the one on stdin when none was.
kv_set() { "$GWBIN" kv set "$1"; }
