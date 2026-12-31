<h1 align="center">Anima</h1>
<p align="center">
  <strong>A little dragon for your Mac who knows when Codex needs you.</strong>
</p>
<p align="center">
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#follow-codex">Follow Codex</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="AGENTS.md">Agent guide</a>
</p>

<p align="center">
  <img src="docs/flight.webp" width="760" alt="Astra lifts off, turns in midair and lands back where she started">
  <br>
  <sub>One round trip · 297 frames · 11.88 seconds</sub>
</p>

**Meet Astra.** Leave Codex working in another window and she’ll cast spells over a book. When she folds her arms and taps her tail, right-click her and choose **Open linked thread** to see what needs your attention.

We wanted a dragon who could turn around **without landing first**. The Codex V2 pet format gives each standard action 4–8 frames. Anima runs its own transparent macOS window, so a wingbeat, a turn and a soft landing can each take as long as they need. It plays at **25 fps** without patching Codex.

## Quick start

**Apple silicon · macOS 14+ · Xcode Command Line Tools**

```sh
git clone --depth 1 https://github.com/jiaxing-guo/Anima.git
cd Anima
./install.sh
```

If Git or Swift is missing, run `xcode-select --install` first. Already [downloaded the ZIP](https://github.com/jiaxing-guo/Anima/archive/refs/heads/main.zip)? Unpack it, open Terminal in the extracted folder and run `./install.sh`.

The script builds, signs locally and launches `~/Applications/Anima.app`. Look for Astra in the lower-right corner and the **moon in the menu bar**. Anima adds no Dock icon or login item. It needs no API key or administrator password, and you can play with Astra even without Codex.

**Try it now** · Double-click Astra to jump, then right-click → **Play animation → Fly**.

## A day with Astra

| Running a tool | Something went wrong | Two quiet minutes |
|:---:|:---:|:---:|
| ![Astra traces a spell above an open book](docs/spell.webp) | ![Her own cloud zaps her horn](docs/error.webp) | ![Astra curls up around her tail and wakes up](docs/sleep.webp) |
| She turns the page. | She pretends that never happened. | Her cloud naps between her horns. |

The dark backdrop is just for these previews. On your desktop, only Astra and her cloud are visible.

| Try this | What happens |
|---|---|
| Click, double-click or drag | She waves, jumps or moves to a spot she’ll remember. |
| Move the pointer around her while she’s idle | She looks in 16 directions. Rest it on her forehead for a head pat. |
| Right-click her or click the moon | Play any of the 10 clips, resize her, hide her or reset her position. |
| Turn off **Fly when idle** | She stays close. You can still send her flying from the menu. |

## Follow Codex

**Follow Codex** is on by default. Anima reads local session events. No hook setup is needed to get started.

- **Thinking or working** · Astra rests her chin on her hand, casts spells or inspects a scroll. On long tasks she occasionally switches things up.
- **Waiting** · A thread that needs input takes priority, even if it’s in another window. **Open linked thread** takes you there when a link is available.
- **Done** · A completed turn can earn a little jump. Interrupted turns don’t, and celebrations have an 18-second cooldown.

> [!TIP]
> Is she reading a scroll while Codex is still coding? The first menu line shows the animation. The second shows the signal Anima received. Check the second line for task status.

<details>
<summary><strong>Optional · Get events directly from Codex Hooks</strong></summary>

After installing Anima, run this in the repository root.

```sh
swift scripts/hooks.swift install
```

1. In the Codex CLI, open `/hooks`. Review the six entries that run `$HOME/Applications/Anima.app/Contents/MacOS/AnimaEvent`. Trust them only if you approve the command.
2. Start a new task and open the moon menu. **Last hook** shows when Anima last received an event.
3. If the timestamp is missing, check that **Follow Codex** is on and the entries are enabled and trusted.

The [setup script](scripts/hooks.swift) backs up an existing `$CODEX_HOME/hooks.json` (default `~/.codex/hooks.json`) and preserves unrelated entries. It registers prompt submission, tool start and finish, permission requests, stop and interrupt. See [Codex Hooks](https://developers.openai.com/codex/hooks/).

</details>

## Privacy

Anima runs locally. It stores preferences and window position, makes no model requests and uploads no conversation data. **Turn off Follow Codex** to stop local reads and event reception. Hiding the window leaves the connection active.

<details>
<summary>Exactly what does Anima read?</summary>

- The [session reader](Sources/Activity.swift) opens `~/.codex/state_5.sqlite` read-only. It checks up to 12 unarchived threads updated in the last 15 minutes and reads at most the last 256 KiB of each changed log in `~/.codex/sessions`. It extracts event types, tool names and message phases without saving the conversation.
- [File notifications](Sources/Watch.swift) trigger updates. A 15-second check catches missed changes. Brief events, custom storage locations and changes to Codex’s local format can affect detection.
- The optional [helper](Sources/Helper.swift) receives hook JSON from Codex. It sends only the session UUID, event name and animation state to Anima. It cannot approve a tool request. Remove the hooks to stop Codex launching the helper.

</details>

## Update or remove

**Update** · Quit Anima from the moon menu. In a Git checkout, run `git pull --ff-only` and then `./install.sh`. For ZIP installs, run the installer from a fresh download.

**Uninstall** · If you enabled hooks, remove them first from the repository root.

```sh
swift scripts/hooks.swift remove
```

Quit Anima and move `~/Applications/Anima.app` to the Trash.

## Build and contribute

Anima uses Swift and AppKit. The [renderer](Sources/Desktop.swift) plays **1,680 transparent PNG frames** across 10 clips, including held poses and secondary motion. The [scheduler](Sources/Behavior.swift) decides when to play them.

| Command | Result |
|---|---|
| `./build.sh` | Build and locally sign `build/Anima.app` without installing. |
| `./build.sh --test` | Test events, hooks, playback and gestures in a logged-in Mac desktop session. |

See [AGENTS.md](AGENTS.md) for the source map, asset layout and test conventions. [Report a bug](https://github.com/jiaxing-guo/Anima/issues/new) with your macOS version, the action you expected and what you saw. Please leave out private session logs.

## License and artwork

[MIT + NO CLAUDE (MITNC-1.0)](LICENSE) permits commercial use subject to its terms. Section 2 excludes Anthropic and other defined parties. It preserves independent users’ choice of tools for their own non-Anthropic purposes. [Original license text](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

Anima is independent of OpenAI. Astra’s artwork was made with AI assistance from character references. Third-party character and trademark rights remain with their holders. Check those rights before redistributing artwork or using it for branding.
