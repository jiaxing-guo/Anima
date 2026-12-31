#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)-$(uname -m)" != Darwin-arm64 ]]; then
  echo 'Anima needs macOS 14+ on Apple silicon. Use a native arm64 terminal.' >&2
  exit 1
fi
xcrun --find swiftc >/dev/null || { echo 'Run xcode-select --install first.' >&2; exit 1; }
target=build/Anima.app/Contents
mkdir -p "$target/MacOS"
compiler=(xcrun swiftc -target arm64-apple-macosx14.0)
core=(Sources/{Behavior,Bridge,Activity}.swift)
desktop=("${core[@]}" Sources/{Watch,Desktop}.swift)
"${compiler[@]}" -O "${desktop[@]}" Sources/main.swift -o "$target/MacOS/Anima"
"${compiler[@]}" -O Sources/{Bridge,Helper}.swift -o "$target/MacOS/AnimaEvent"
codesign --force --sign - "$target/MacOS/AnimaEvent"
cp Info.plist "$target/"
rm -rf "$target/Resources"
ditto --noextattr --norsrc Resources "$target/Resources"
codesign --force --sign - build/Anima.app
codesign --verify --strict --deep build/Anima.app
echo "Built build/Anima.app"
if [[ ${1:-} == --test ]]; then
  "${compiler[@]}" "${core[@]}" Tests/Tests.swift -o build/tests
  build/tests
  "${compiler[@]}" Sources/Watch.swift Tests/WatchTest.swift -o build/watchtest
  build/watchtest
  "${compiler[@]}" -D BRIDGE_TEST Sources/{Bridge,Helper}.swift -o build/TestEvent
  "${compiler[@]}" -D BRIDGE_TEST Sources/Bridge.swift Tests/BridgeTest.swift -o build/bridgetest
  build/bridgetest
  xcrun swiftc scripts/hooks.swift -o build/hooks
  bash Tests/hooks.sh
  probe=build/Playback.app/Contents
  mkdir -p "$probe/MacOS"
  ln -sfn "$PWD/Resources" "$probe/Resources"
  "${compiler[@]}" "${desktop[@]}" Tests/Playback.swift -o "$probe/MacOS/Playback"
  "$probe/MacOS/Playback" -linked NO -lively YES -wander YES -sleep YES -gaze YES
fi
