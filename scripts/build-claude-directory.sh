#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
source_dir=${1:-"$root/plugins/nebu-cli"}
out=${2:-"$root/plugins/nebu-cli-claude"}
mkdir "$out"
cp -R "$source_dir/.claude-plugin" "$source_dir/assets" "$source_dir/skills" \
  "$source_dir/LICENSE" "$source_dir/README.md" "$source_dir/bin" "$source_dir/SHA256SUMS" "$out/"
mkdir -p "$out/scripts"
cp "$root/scripts/claude-directory-launcher.sh" "$out/scripts/nebu-launcher.sh"
for platform in darwin-arm64 darwin-x64 linux-arm64 linux-x64; do
  mkdir -p "$out/libexec/$platform"
  gzip -9nc "$source_dir/libexec/$platform/nebu" > "$out/libexec/$platform/nebu.gz"
done
oversized=$(find "$out" -type f -size +5242880c -print)
if [ -n "$oversized" ]; then
  printf 'Claude directory files over 5 MiB:\n%s\n' "$oversized" >&2
  exit 1
fi
