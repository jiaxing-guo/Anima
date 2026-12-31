# Anima contributor guide

Anima is a Swift/AppKit menu bar companion for Codex on Apple silicon, macOS 14+. The app owns its renderer and uses local Codex events for activity. Astra is the bundled character.

## Commands

Run from the repository root in a native arm64 macOS terminal with Xcode Command Line Tools.

| Goal | Command | Result |
|---|---|---|
| Build | `./build.sh` | Locally signed `build/Anima.app` |
| Test | `./build.sh --test` | Synthetic SQLite and hook tests, filesystem events, all animation frames and UI transitions. Requires a logged-in desktop. |
| Install | `./install.sh` | Installs to `~/Applications` and launches Anima |
| Optional hooks | `swift scripts/hooks.swift install` or `remove` | Changes user configuration. Only when requested. The user reviews trust in Codex. |

Builds and tests require no network, credentials, Codex login or live conversation. Keep test data synthetic. Do not run the installer or change real hook files just to run tests.

## Where to work

- `Sources/Activity.swift` parses a limited set of event fields and selects a session. `Watch.swift` handles file writes. Never persist raw event payloads.
- `Sources/Bridge.swift` maps hook inputs and carries small local messages. `Helper.swift` is a separate executable. Keep hook handling passive.
- `Sources/Behavior.swift` schedules ambient actions. `Sources/Desktop.swift` hosts the floating panel, interaction and playback. `Sources/main.swift` starts the app.
- `Resources/<move>/` holds numbered transparent 264 × 264 PNGs, starting at 0 with no gaps, 25 fps. `path.json` is one horizontal offset per flight frame. `gaze.png` has 16 clockwise directions starting at up, in two rows of eight 192 × 208 cells.
- Changing clip lengths requires checking the flight, sleep and touch cues in Desktop.swift. Update both READMEs and frame tests when timing changes.
- Use `Tests/` for regression cases. Keep UI strings and docs aligned in English and Simplified Chinese. Keep build products, real session IDs, absolute personal paths and hook backups out of Git.
