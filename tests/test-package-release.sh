#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT HUP INT TERM

work="$temporary/work"
plugin="$work/build/nebu-cli"
fake_path="$temporary/fake-path"
npm_args="$temporary/npm-args"

mkdir -p "$work/build" "$fake_path"
cp -R "$ROOT/plugins/nebu-cli" "$plugin"

cat > "$fake_path/npm" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$NPM_ARGS_FILE"
EOF
chmod 755 "$fake_path/npm"

(
  cd "$work"
  PATH="$fake_path:$PATH" NPM_ARGS_FILE="$npm_args" \
    "$ROOT/scripts/package-release.sh" build/nebu-cli dist
)

# The CLI-owned references must travel with both review archives.
for archive in "$work/dist/nebu-codex-plugin-v$(cat "$ROOT/VERSION").zip" "$work/dist/nebu-claude-plugin-v$(cat "$ROOT/VERSION").zip"; do
  unzip -Z1 "$archive" | grep -q '^nebu-cli/skills/nebu-cli/references/setup.md$'
done

packed_path=$(sed -n '2p' "$npm_args")
[ "$packed_path" = "$plugin" ] || {
  printf 'expected npm pack to receive %s, got %s\n' "$plugin" "$packed_path" >&2
  exit 1
}

printf 'package release tests passed\n'
