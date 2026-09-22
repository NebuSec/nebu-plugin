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

relative_binary="libexec/$plugin_os-$plugin_arch/nebu"
binary="$PLUGIN_ROOT/$relative_binary"
checksums="$PLUGIN_ROOT/SHA256SUMS"

if [ ! -f "$binary" ]; then
  printf 'error: bundled NebuSec executable is missing: %s\n' "$relative_binary" >&2
  exit 1
fi
if [ ! -x "$binary" ]; then
  printf 'error: bundled NebuSec executable is not executable: %s\n' "$relative_binary" >&2
  exit 1
fi
if [ ! -f "$checksums" ]; then
  printf 'error: bundled NebuSec checksum manifest is missing\n' >&2
  exit 1
fi

expected=$(awk -v path="$relative_binary" '$2 == path { print $1; exit }' "$checksums")
if [ -z "$expected" ]; then
  printf 'error: no checksum is recorded for %s\n' "$relative_binary" >&2
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum "$binary" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  actual=$(shasum -a 256 "$binary" | awk '{print $1}')
else
  printf 'error: SHA-256 utility not found (need sha256sum or shasum)\n' >&2
  exit 1
fi

if [ "$actual" != "$expected" ]; then
  printf 'error: checksum verification failed for %s\n' "$relative_binary" >&2
  exit 1
fi

exec "$binary" "$@"
