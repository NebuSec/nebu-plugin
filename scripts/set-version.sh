#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
  printf 'usage: %s <version>\n' "$0" >&2
  exit 2
fi

VERSION=$1
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

case "$VERSION" in
  ''|*[!0-9.]*|.*|*.)
    printf 'error: version must be a plain semantic version such as 1.2.3\n' >&2
    exit 2
    ;;
esac

update_version() {
  file=$1
  filter=$2
  temporary="$file.tmp.$$"
  jq --arg version "$VERSION" "$filter" "$file" > "$temporary"
  mv "$temporary" "$file"
}

printf '%s\n' "$VERSION" > "$ROOT/VERSION"
printf '%s\n' "$VERSION" > "$ROOT/plugins/nebu-cli/VERSION"
update_version "$ROOT/package.json" '.version = $version'
update_version "$ROOT/plugins/nebu-cli/package.json" '.version = $version'
update_version "$ROOT/plugins/nebu-cli/plugin.json" '.version = $version'
update_version "$ROOT/plugins/nebu-cli/.codex-plugin/plugin.json" '.version = $version'
update_version "$ROOT/plugins/nebu-cli/.claude-plugin/plugin.json" '.version = $version'
update_version "$ROOT/.agents/plugins/marketplace.json" '(.plugins[] | select(.name == "nebu-cli").source.version) = $version'
update_version "$ROOT/.claude-plugin/marketplace.json" '(.plugins[] | select(.name == "nebu-cli").source.version) = $version'

printf 'updated plugin version to %s\n' "$VERSION" >&2
