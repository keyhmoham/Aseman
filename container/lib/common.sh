# Shared helpers for the container's entrypoint. Sourced, never run.

# A deployment from before the rename (Aseman → Buddy) still sets ASEMAN_* variables
# (the database URL, the server name, the Bale tokens, …). Each one is copied to its
# BUDDY_* name unless that is already set, so an upgrade needs no change of settings.
for _legacy in $(compgen -e | grep '^ASEMAN_' || true); do
  _name="BUDDY_${_legacy#ASEMAN_}"
  if [ -z "${!_name:-}" ] && [ -n "${!_legacy:-}" ]; then
    export "$_name=${!_legacy}"
    printf '[buddy] using the old %s as %s; rename it in the service settings\n' "$_legacy" "$_name" >&2
  fi
done
unset _legacy _name

DATA="${BUDDY_DATA:-/data}"
RUN="$DATA/runtime"
OPT=/opt/buddy

log() { printf '[buddy] %s\n' "$*" >&2; }
die() { log "ERROR: $*"; exit 1; }

# secret NAME prints a secret that is made once and then kept in the database
# (see postgres.sh), so tokens survive restarts and redeploys: the bridges'
# registrations name them. A copy is kept for this run only, outside the
# persistent volume. A volume from before the database moved is read once, so
# that a person's sessions stay valid.
SECRETS="${BUDDY_SECRETS_DIR:-/run/buddy/secrets}"
secret() {
  local f="$SECRETS/$1" v
  if [ ! -s "$f" ]; then
    if [ -s "$DATA/secrets/$1" ]; then
      v="$(kv_set "$1" < "$DATA/secrets/$1")" || die "could not keep the secret $1 in the database"
    else
      v="$("$GWBIN" kv random "$1")" || die "could not read or make the secret $1 in the database"
    fi
    ( umask 077; printf '%s' "$v" > "$f" )
  fi
  cat "$f"
}

# yaml_regex_escape escapes a host name for a YAML regex ("a.b" -> "a\.b").
yaml_regex_escape() { printf '%s' "${1//./\\.}"; }

# wait_for NAME CMD... retries CMD until it succeeds. A first start can take
# minutes (the homeserver builds its whole database schema), so the default is
# generous; supervisord restarts whatever finally gives up.
wait_for() {
  local name="$1"; shift
  local i max=$(( ${WAIT_SECONDS:-600} * 2 ))
  for i in $(seq 1 "$max"); do
    if "$@" >/dev/null 2>&1; then return 0; fi
    sleep 0.5
  done
  log "gave up waiting for $name"
  return 1
}

# platforms prints the platform table the gateway publishes.
platforms() { cat "$OPT/platforms.json"; }

# platform_field ID FIELD prints one field of a platform's row.
platform_field() { platforms | jq -r --arg id "$1" '.[] | select(.id==$id) | .'"$2"; }

# is_enabled ID says whether the person running the container asked for it.
# BUDDY_BRIDGES is a comma or space separated list, or "all"; empty means none.
is_enabled() {
  local want="${BUDDY_BRIDGES:-}" id
  want="${want//,/ }"
  for id in $want; do
    [ "$id" = all ] && return 0
    [ "$id" = "$1" ] && return 0
  done
  return 1
}

# built_in ID says whether this image contains the bridge's binary.
built_in() { [ -x "/opt/bridges/bin/$(platform_field "$1" bin)" ]; }
