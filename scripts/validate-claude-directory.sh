#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
  printf 'usage: %s <complete-plugin-directory> <claude-directory>\n' "$0" >&2
  exit 2
fi

plugin=$1
claude=$2
cmp "$plugin/SHA256SUMS" "$claude/SHA256SUMS"
diff -qr "$plugin/skills" "$claude/skills"

for platform in darwin-arm64 darwin-x64 linux-arm64 linux-x64; do
  relative="libexec/$platform/nebu"
  compressed="$claude/$relative.gz"
  test -s "$compressed"
  gzip -t "$compressed"
  gzip -dc "$compressed" | cmp - "$plugin/$relative"
done

oversized=$(find "$claude" -type f -size +5242880c -print)
if [ -n "$oversized" ]; then
  printf 'Claude directory files over 5 MiB:\n%s\n' "$oversized" >&2
  exit 1
fi
