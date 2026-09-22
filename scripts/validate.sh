#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PLUGIN=${1:-"$ROOT/plugins/nebu-cli"}

sh -n "$PLUGIN/bin/nebu"
sh -n "$PLUGIN/scripts/nebu-launcher.sh"
sh -n "$PLUGIN/skills/nebu-cli/scripts/nebu"
node "$ROOT/scripts/validate.mjs" "$PLUGIN"
