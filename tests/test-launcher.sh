#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT HUP INT TERM
plugin="$temporary/plugin"
cp -R "$ROOT/plugins/nebu-cli" "$plugin"

case "$(uname -s)" in
  Linux) plugin_os=linux ;;
  Darwin) plugin_os=darwin ;;
  *) printf 'skipping launcher test on unsupported host\n'; exit 0 ;;
esac
case "$(uname -m)" in
  x86_64|amd64) plugin_arch=x64 ;;
  arm64|aarch64) plugin_arch=arm64 ;;
  *) printf 'skipping launcher test on unsupported architecture\n'; exit 0 ;;
esac

relative="libexec/$plugin_os-$plugin_arch/nebu"
mkdir -p "$(dirname -- "$plugin/$relative")"
cat > "$plugin/$relative" <<'EOF'
#!/bin/sh
printf 'child:%s\n' "$*"
exit 7
EOF
chmod 755 "$plugin/$relative"

if command -v sha256sum >/dev/null 2>&1; then
  digest=$(sha256sum "$plugin/$relative" | awk '{print $1}')
else
  digest=$(shasum -a 256 "$plugin/$relative" | awk '{print $1}')
fi
printf '%s  %s\n' "$digest" "$relative" > "$plugin/SHA256SUMS"

set +e
output=$("$plugin/bin/nebu" 'hello world')
result=$?
set -e
[ "$result" -eq 7 ] || { printf 'expected child exit 7, got %s\n' "$result" >&2; exit 1; }
[ "$output" = 'child:hello world' ] || { printf 'unexpected launcher output: %s\n' "$output" >&2; exit 1; }

# npm exposes package binaries through node_modules/.bin symlinks. The wrapper
# must resolve that symlink before calculating the package root.
npm_root="$temporary/npm-install"
mkdir -p "$npm_root/node_modules/@nebusec" "$npm_root/node_modules/.bin"
cp -R "$plugin" "$npm_root/node_modules/@nebusec/nebu-plugin"
ln -s ../@nebusec/nebu-plugin/bin/nebu "$npm_root/node_modules/.bin/nebu"
set +e
output=$("$npm_root/node_modules/.bin/nebu" npm-link)
result=$?
set -e
[ "$result" -eq 7 ] || { printf 'expected npm-linked child exit 7, got %s\n' "$result" >&2; exit 1; }
[ "$output" = 'child:npm-link' ] || { printf 'unexpected npm-linked output: %s\n' "$output" >&2; exit 1; }

printf '\n# tampered\n' >> "$plugin/$relative"
if "$plugin/skills/nebu-cli/scripts/nebu" probe >"$temporary/out" 2>"$temporary/err"; then
  printf 'tampered binary unexpectedly ran\n' >&2
  exit 1
fi
grep -q 'checksum verification failed' "$temporary/err"

mkdir -p "$temporary/fake-path"
cat > "$temporary/fake-path/uname" <<'EOF'
#!/bin/sh
case "$1" in
  -s) printf 'Plan9\n' ;;
  -m) printf 'mips\n' ;;
  *) printf 'Plan9\n' ;;
esac
EOF
chmod 755 "$temporary/fake-path/uname"
if PATH="$temporary/fake-path:$PATH" "$plugin/bin/nebu" >"$temporary/out" 2>"$temporary/err"; then
  printf 'unsupported operating system unexpectedly ran\n' >&2
  exit 1
fi
grep -q 'does not support operating system Plan9' "$temporary/err"

printf 'launcher tests passed\n'
