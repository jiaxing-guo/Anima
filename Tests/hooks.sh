#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" CODEX_HOME="$tmp/codex"
helper="$HOME/Applications/Anima.app/Contents/MacOS"
mkdir -p "$helper" "$CODEX_HOME"
ln -s /usr/bin/true "$helper/AnimaEvent"
file="$CODEX_HOME/hooks.json"
echo '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"other"}]}]},"keep":true}' > "$file"
build/hooks install
cp "$file" "$tmp/once"
build/hooks install
cmp "$tmp/once" "$file"
test "$(grep -c AnimaEvent "$file")" -eq 6
build/hooks remove
grep -q '"other"' "$file"
grep -q '"keep"' "$file"
if grep -q AnimaEvent "$file"; then exit 1; fi
echo 'invalid' > "$file"
if build/hooks install 2>/dev/null; then exit 1; fi
grep -qx invalid "$file"
echo 'Hook setup and removal passed'
