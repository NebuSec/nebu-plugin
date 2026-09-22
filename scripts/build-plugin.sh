#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
  printf 'usage: %s <version> <artifact-directory> <output-directory>\n' "$0" >&2
  exit 2
fi

VERSION=$1
ARTIFACTS=$2
OUTPUT=$3
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SOURCE="$ROOT/plugins/nebu-cli"
PLATFORMS="linux-x64 linux-arm64 darwin-x64 darwin-arm64"

case "$VERSION" in
  ''|*[!0-9.]*|.*|*.)
    printf 'error: version must be a plain semantic version such as 1.2.3\n' >&2
    exit 2
    ;;
esac

if [ ! -d "$ARTIFACTS" ]; then
  printf 'error: artifact directory not found: %s\n' "$ARTIFACTS" >&2
  exit 1
fi
if [ -e "$OUTPUT" ] && [ -n "$(find "$OUTPUT" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
  printf 'error: output directory must not exist or must be empty: %s\n' "$OUTPUT" >&2
  exit 1
fi

mkdir -p "$OUTPUT"
cp -R "$SOURCE/." "$OUTPUT/"

for key in $PLATFORMS; do
  archive="$ARTIFACTS/nebu-$key.tar.gz"
  destination="$OUTPUT/libexec/$key"
  if [ ! -f "$archive" ]; then
    printf 'error: required artifact is missing: %s\n' "$archive" >&2
    exit 1
  fi
  mkdir -p "$destination"
  tar -xzf "$archive" -C "$destination" nebu
  chmod 755 "$destination/nebu"
  if command -v xattr >/dev/null 2>&1; then
    xattr -c "$destination/nebu" 2>/dev/null || true
  fi
done

stamp_version() {
  file=$1
  temporary="$file.tmp.$$"
  jq --arg version "$VERSION" '.version = $version' "$file" > "$temporary"
  mv "$temporary" "$file"
}

stamp_version "$OUTPUT/plugin.json"
stamp_version "$OUTPUT/.codex-plugin/plugin.json"
stamp_version "$OUTPUT/.claude-plugin/plugin.json"
stamp_version "$OUTPUT/package.json"
printf '%s\n' "$VERSION" > "$OUTPUT/VERSION"

: > "$OUTPUT/SHA256SUMS"
for key in $PLATFORMS; do
  relative="libexec/$key/nebu"
  if command -v sha256sum >/dev/null 2>&1; then
    digest=$(sha256sum "$OUTPUT/$relative" | awk '{print $1}')
  else
    digest=$(shasum -a 256 "$OUTPUT/$relative" | awk '{print $1}')
  fi
  printf '%s  %s\n' "$digest" "$relative" >> "$OUTPUT/SHA256SUMS"
done

"$ROOT/scripts/validate.sh" "$OUTPUT"
printf 'assembled nebu-cli plugin %s at %s\n' "$VERSION" "$OUTPUT" >&2
