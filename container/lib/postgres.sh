# The database server: bundled by default, or an external one.
#
# Bundled: Postgres in /data/postgres, listening on 127.0.0.1 only, with one
# role and one database per service (Synapse and each bridge: bridges must not
# share a database with each other or with Synapse).
#
# External: ASEMAN_DATABASE_URL=postgres://user:password@host:port, a role that
# may create databases. User and password must not need percent-encoding.

PGDATA="$DATA/postgres"
PG_USER=aseman

postgres_setup() {
  PG_PASS="$(secret pg_password)"
  if [ -n "${ASEMAN_DATABASE_URL:-}" ]; then
    local u="${ASEMAN_DATABASE_URL#*://}"
    PG_USER="${u%%:*}"; u="${u#*:}"
    PG_PASS="${u%%@*}"; u="${u#*@}"
    PG_HOST="${u%%:*}"; PG_PORT="${u#*:}"; PG_PORT="${PG_PORT%%/*}"
    [ -n "$PG_USER" ] && [ -n "$PG_PASS" ] && [ -n "$PG_HOST" ] || die "ASEMAN_DATABASE_URL must look like postgres://user:password@host:port"
    [ "$PG_PORT" = "$PG_HOST" ] && PG_PORT=5432
    PG_BUNDLED=0
    return
  fi
  PG_HOST=127.0.0.1; PG_PORT=5432; PG_BUNDLED=1
  install -d -o postgres -g postgres -m 700 "$PGDATA" /run/postgresql
  chown postgres:postgres /run/postgresql
  if [ ! -s "$PGDATA/PG_VERSION" ]; then
    log "creating the database cluster"
    local pw; pw="$(mktemp)"; printf '%s' "$PG_PASS" > "$pw"; chown postgres "$pw"
    su-exec postgres initdb -D "$PGDATA" -E UTF8 --locale=C -U postgres -A scram-sha-256 --pwfile="$pw" >/dev/null
    rm -f "$pw"
  fi
  # Only this container's own processes may connect: the socket for the
  # administrator, 127.0.0.1 with a password for everything else.
  cat > "$PGDATA/pg_hba.conf" <<HBA
local all postgres trust
local all all reject
host  all all 127.0.0.1/32 scram-sha-256
host  all all ::1/128 reject
HBA
  cat > "$PGDATA/postgresql.conf" <<CONF
listen_addresses = '127.0.0.1'
port = $PG_PORT
unix_socket_directories = '/run/postgresql'
max_connections = 100
shared_buffers = 64MB
password_encryption = scram-sha-256
log_destination = 'stderr'
logging_collector = off
CONF
  chown postgres:postgres "$PGDATA/pg_hba.conf" "$PGDATA/postgresql.conf"
}

# pg_admin runs psql as the administrator (bundled: over the socket).
pg_admin() {
  if [ "$PG_BUNDLED" = 1 ]; then
    su-exec postgres psql -h /run/postgresql -U postgres -v ON_ERROR_STOP=1 -tA "$@"
  else
    PGPASSWORD="$PG_PASS" psql -h "$PG_HOST" -p "$PG_PORT" -U "$PG_USER" -d postgres -v ON_ERROR_STOP=1 -tA "$@"
  fi
}

# postgres_databases NAME... makes the role and the databases. The bundled
# server is started for this and stopped again; supervisord runs it for good.
postgres_databases() {
  if [ "$PG_BUNDLED" = 1 ]; then
    su-exec postgres pg_ctl -D "$PGDATA" -o "-c listen_addresses=''" -w -l /tmp/pg-setup.log start >/dev/null 2>&1 \
      || { cat /tmp/pg-setup.log >&2; die "the bundled database did not start (its log is above)"; }
  fi
  if [ "$PG_BUNDLED" = 1 ]; then
    pg_admin -c "DO \$\$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='$PG_USER') THEN CREATE ROLE $PG_USER LOGIN PASSWORD '$PG_PASS'; END IF; END \$\$;" >/dev/null
    pg_admin -c "ALTER ROLE $PG_USER PASSWORD '$PG_PASS'" >/dev/null
  fi
  local db
  for db in "$@"; do
    if [ "$(pg_admin -c "SELECT 1 FROM pg_database WHERE datname='$db'")" != 1 ]; then
      log "creating database $db"
      # Synapse refuses a database that is not C-collated.
      pg_admin -c "CREATE DATABASE $db OWNER $PG_USER ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C' TEMPLATE template0" >/dev/null
    fi
  done
  if [ "$PG_BUNDLED" = 1 ]; then
    su-exec postgres pg_ctl -D "$PGDATA" -m fast -w stop >/dev/null
  fi
}

# pg_uri DB prints the connection URI of a database.
pg_uri() { printf 'postgres://%s:%s@%s:%s/%s?sslmode=disable' "$PG_USER" "$PG_PASS" "$PG_HOST" "$PG_PORT" "$1"; }
