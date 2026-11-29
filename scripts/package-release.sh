#!/bin/sh
set -eu

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  printf 'usage: %s <assembled-plugin-directory> <output-directory> [runtime-artifact-directory]\n' "$0" >&2
  exit 2
fi

PLUGIN=$(CDPATH= cd -- "$1" && pwd)
OUTPUT=$2
RUNTIME_ARTIFACTS=${3:-}
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

"$ROOT/scripts/validate.sh" "$PLUGIN"
VERSION=$(sed -n '1p' "$PLUGIN/VERSION")

if [ -e "$OUTPUT" ] && [ -n "$(find "$OUTPUT" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
  printf 'error: output directory must not exist or must be empty: %s\n' "$OUTPUT" >&2
  exit 1
fi
mkdir -p "$OUTPUT"
OUTPUT=$(CDPATH= cd -- "$OUTPUT" && pwd)

temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT HUP INT TERM

mkdir -p "$temporary/codex/nebu-cli" "$temporary/claude/nebu-cli"
cp -R "$PLUGIN/." "$temporary/codex/nebu-cli/"
cp -R "$PLUGIN/." "$temporary/claude/nebu-cli/"
rm -rf "$temporary/codex/nebu-cli/.claude-plugin"
rm -rf "$temporary/claude/nebu-cli/.codex-plugin"
rm -f "$temporary/claude/nebu-cli/plugin.json"

(cd "$temporary/codex" && zip -qry "$OUTPUT/nebu-codex-plugin-v$VERSION.zip" nebu-cli)
(cd "$temporary/claude" && zip -qry "$OUTPUT/nebu-claude-plugin-v$VERSION.zip" nebu-cli)

npm_config_cache="$temporary/npm-cache" npm pack "$PLUGIN" --pack-destination "$OUTPUT" >/dev/null

if [ -n "$RUNTIME_ARTIFACTS" ]; then
  for key in linux-x64 linux-arm64 darwin-x64 darwin-arm64; do
    artifact="$RUNTIME_ARTIFACTS/nebu-$key.tar.gz"
    if [ ! -f "$artifact" ]; then
      printf 'error: runtime release artifact is missing: %s\n' "$artifact" >&2
      exit 1
    fi
    cp "$artifact" "$OUTPUT/"
  done
fi

: > "$OUTPUT/SHA256SUMS"
for artifact in "$OUTPUT"/*.zip "$OUTPUT"/*.tgz "$OUTPUT"/nebu-*.tar.gz; do
  [ -f "$artifact" ] || continue
  name=${artifact##*/}
  if command -v sha256sum >/dev/null 2>&1; then
    digest=$(sha256sum "$artifact" | awk '{print $1}')
  else
    digest=$(shasum -a 256 "$artifact" | awk '{print $1}')
  fi
  printf '%s  %s\n' "$digest" "$name" >> "$OUTPUT/SHA256SUMS"
done

printf 'created release artifacts in %s\n' "$OUTPUT" >&2
