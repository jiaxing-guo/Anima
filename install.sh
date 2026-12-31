#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
destination="$HOME/Applications/Anima.app"
if [[ -e "$destination" ]] && [[ $(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$destination/Contents/Info.plist") != org.anima.desktop ]]; then
  echo "Another app already uses $destination. Move it before installing." >&2
  exit 1
fi
if pgrep -x -u "$(id -u)" Anima >/dev/null; then
  echo "Quit Anima from the menu bar, then run this installer again." >&2
  exit 1
fi
./build.sh
mkdir -p "$HOME/Applications"
ditto build/Anima.app "$destination"
codesign --verify --strict --deep "$destination"
echo "Installed $destination"
if [[ ${ANIMA_NO_LAUNCH:-0} != 1 ]]; then open "$destination"; fi
