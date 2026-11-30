#!/bin/sh
set -eu

PLUGIN_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

case "$(uname -s)" in
  Linux) plugin_os=linux ;;
  Darwin) plugin_os=darwin ;;
  *)
    printf 'error: nebu-cli plugin does not support operating system %s\n' "$(uname -s)" >&2
    exit 1
    ;;
esac

case "$(uname -m)" in
  x86_64|amd64) plugin_arch=x64 ;;
  arm64|aarch64) plugin_arch=arm64 ;;
  *)
    printf 'error: nebu-cli plugin does not support architecture %s\n' "$(uname -m)" >&2
    exit 1
    ;;
esac

relative="libexec/$plugin_os-$plugin_arch/nebu"
expected=$(awk -v path="$relative" '$2 == path { print $1 }' "$PLUGIN_ROOT/SHA256SUMS")
case "$expected" in *[!0-9a-f]*|'') exit 1 ;; esac
[ "${#expected}" -eq 64 ] || exit 1
umask 077
cache="${XDG_CACHE_HOME:-$HOME/.cache}/nebusec/cli/$expected"
mkdir -p "$cache"
binary="$cache/nebu"
verify() {
  if command -v sha256sum >/dev/null 2>&1; then
    digest=$(sha256sum < "$1") || return 1
  else
    digest=$(shasum -a 256 < "$1") || return 1
  fi
  [ "${digest%% *}" = "$expected" ]
}
if [ ! -f "$binary" ] || ! verify "$binary"; then
  tmp=$(mktemp "$cache/.nebu.XXXXXX")
  trap 'rm -f "$tmp"' EXIT
  gzip -dc "$PLUGIN_ROOT/$relative.gz" > "$tmp"
  verify "$tmp" || { echo 'Bundled CLI checksum mismatch' >&2; exit 1; }
  chmod 700 "$tmp"
  mv -f "$tmp" "$binary"
  trap - EXIT
fi
exec "$binary" "$@"
