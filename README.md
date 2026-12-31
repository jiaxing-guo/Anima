# Anima

[简体中文](README.zh-CN.md) · [Install](#install) · [Agent guide](AGENTS.md) · [MITNC-1.0](LICENSE)

**A macOS desktop companion for Codex with room for longer animations.** Astra casts spells while tools run, taps her tail while waiting for input, and curls up for a nap when the work is done.

![Astra takes off, banks through a midair turn and lands](docs/flight.webp)

Codex’s V2 pet sheet gives each standard action 4–8 frames. Anima reads local activity and draws its own transparent window. Each clip has its own timeline at **25 fps**. The flight above runs for **297 frames** (11.88 seconds), including takeoff, a midair turn and landing. Codex stays untouched.

| Spellcasting · 110 frames | A little thunder · 144 frames | Nap and wake-up · 260 frames |
|:---:|:---:|:---:|
| ![A spell rises from a book](docs/spell.webp) | ![A cloud startles Astra](docs/error.webp) | ![Astra uses her tail as a pillow](docs/sleep.webp) |

The included Astra character has **10 clips, 1,680 transparent frames and 16 pointer directions**. Frame counts include timed holds and secondary motion. Previews use a dark background for contrast. The desktop window is transparent.

## Install

Requires an **Apple silicon Mac running macOS 14 or later** and Xcode Command Line Tools. If needed, run `xcode-select --install` once and finish the macOS installer. Download and extract the repository, or clone it. In the repository root run

```sh
./install.sh
```

This builds, signs locally, installs to `~/Applications/Anima.app` and launches Anima. No sudo, API key, package manager or server is required. Look for Astra near the lower right corner and a moon in the menu bar. No Dock icon or login item is added. The app works without Codex.

To update, quit Anima and rerun the installer. For a build only, run `./build.sh`. To run the full test suite in a logged-in graphical session, use `./build.sh --test`.

## Interact

| Gesture | Result |
|---|---|
| Click / double-click / drag | Wave / jump / reposition |
| Move within the pet window / hover over her forehead | Look toward the pointer / close her eyes |
| Right-click Astra or click the menu bar moon | Play any clip, resize, hide, reset position or quit |
| Open linked thread | Open the associated Codex thread when one is available |

While idle, Astra rotates through waving, thinking and flying. After two minutes she can sleep. Long tasks occasionally prompt a different gesture. The first menu line shows the animation and the second shows the activity signal. An ambient review gesture alone does not mean a review is running. Toggle automatic flight, gestures, pointer interaction and sleep separately.

## Codex integration

**Follow Codex** is on by default. Anima watches local session writes and reads recent events. It can infer work, thinking, review, waiting, error and completion. A completed turn can trigger a jump. Interruptions do not count as completions. Concurrent tasks prioritize waiting for input. The selected session may differ from the foreground window.

**Optional hooks** provide direct signals for prompt submission, tool start and finish, permission requests, turn completion and interruption. After installing the app, run

```sh
swift scripts/hooks.swift install
```

Open `/hooks` in the Codex CLI, inspect the six commands pointing to `$HOME/Applications/Anima.app/Contents/MacOS/AnimaEvent`, and trust them if you agree. Start a new task. Check **Last hook** in Anima’s menu. The installer preserves unrelated entries and backs up an existing hooks file before editing it. [Codex hooks documentation](https://developers.openai.com/codex/hooks/)

### Local data and limitations

- The app uses macOS file notifications and a 15-second reconciliation timer. It reads the index at `~/.codex/state_5.sqlite` and up to the last 256 KiB of changed logs in `~/.codex/sessions` for up to 12 recent unarchived threads updated within 15 minutes. Other profiles and storage layouts may need changes. Short or missing events can be missed.
- Anima stores preferences and window position. It does not save conversations, upload events or make model requests. Codex supplies JSON to the optional helper, which passes only a session UUID, event name and animation state to the desktop app. No commands or approvals are issued.
- Turn off **Follow Codex** to stop the listener and local reads. Hiding the pet only hides the window. To stop Codex from invoking the helper, remove the hooks below.

## Remove

If you enabled hooks, run this from the repository **before deleting the app** to remove Anima’s entries from `$CODEX_HOME/hooks.json` (default `~/.codex/hooks.json`).

```sh
swift scripts/hooks.swift remove
```

Quit Anima from the menu bar and move `~/Applications/Anima.app` to the Trash.

## License and artwork

Anima uses [MIT + NO CLAUDE (MITNC-1.0)](LICENSE). Commercial use is permitted subject to the license terms. Section 2 excludes Anthropic and the other parties it defines, and preserves independent users’ choice of tools for their own non-Anthropic purposes. See the [frozen 1.0 text](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE).

Anima is an independent project with no OpenAI affiliation or endorsement. Astra is AI-assisted artwork based on character references. Third-party character and trademark rights remain with their holders. Review any applicable rights before redistributing artwork or using it for branding.
