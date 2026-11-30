#!/bin/sh
# Builds the mautrix bridges named on the command line, at the version pinned in
# the gateway's platform table (aseman-gateway platforms), into /out/bin.
#
# It builds each exactly as upstream's own Dockerfile does (Go, cgo against
# libolm), without modifying the source: the bridges are AGPL-3.0 and are
# shipped unmodified (see NOTICE.md). Signal also needs Rust for libsignal, and
# uses upstream's build-rust.sh for it.
set -eu

table=/platforms.json
mkdir -p /out/bin /out/share /src
[ "$#" -gt 0 ] || { echo "no bridges to build"; exit 0; }

for id in "$@"; do
  row="$(jq -c --arg id "$id" '.[] | select(.id==$id)' "$table")"
  [ -n "$row" ] || { echo "unknown or unbuildable platform: $id" >&2; exit 1; }
  repo="$(echo "$row" | jq -r .repo)"; ref="$(echo "$row" | jq -r .ref)"
  cmd="$(echo "$row" | jq -r .cmd)"; bin="$(echo "$row" | jq -r .bin)"
  dir="/src/$(echo "$repo" | tr / _)"

  if [ ! -d "$dir" ]; then
    echo "== fetching $repo @ $ref"
    case "$ref" in
      v*) git clone --quiet --depth 1 --branch "$ref" "https://github.com/$repo.git" "$dir" ;;
      *)  # a commit: upstream has no release to name
          git init --quiet "$dir"
          git -C "$dir" remote add origin "https://github.com/$repo.git"
          git -C "$dir" fetch --quiet --depth 1 origin "$ref"
          git -C "$dir" checkout --quiet FETCH_HEAD ;;
    esac
  fi
  commit="$(git -C "$dir" rev-parse HEAD)"

  if [ "$id" = signal ]; then
    # libsignal is a Rust library linked in statically (upstream's recipe).
    apk add --no-cache rust cargo protoc cmake clang-dev protobuf-dev g++ make musl-dev zlib-dev >/dev/null
    ( cd "$dir" && git submodule update --init --depth 1 --quiet && ./build-rust.sh )
    cp "$dir"/pkg/libsignalgo/libsignal/target/*/libsignal_ffi.a "$dir"/
    export LIBRARY_PATH="$dir"
  fi

  # A bridge pinned to a commit has no release: its tag must say "unknown" (a commit hash
  # where a version belongs makes the bridge panic when it starts).
  tag="$ref"; case "$ref" in v*) ;; *) tag=unknown ;; esac
  echo "== building $bin"
  target="./$cmd"; [ -n "$cmd" ] || target="."
  ( cd "$dir" && go build -trimpath \
      -ldflags "-s -w -X main.Tag=$tag -X main.Commit=$commit -X main.BuildTime=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      -o "/out/bin/$bin" "$target" )
  unset LIBRARY_PATH
  # A legacy bridge cannot print its own example config (-e is a megabridge flag): keep
  # the one in its repository, which the entrypoint starts from.
  if [ "$(echo "$row" | jq -r .protocol)" = discord-legacy ]; then
    mkdir -p "/out/share/$id" && cp "$dir/example-config.yaml" "/out/share/$id/example-config.yaml"
  fi
  # It must start (this catches a missing shared library) and say what it is.
  "/out/bin/$bin" --version
done
