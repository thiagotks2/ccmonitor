<p align="center">
  <img src="docs/images/icon.png" width="128" alt="CCMonitor icon">
</p>

<h1 align="center">CCMonitor</h1>

<p align="center">
  A native macOS menu bar app that shows your <a href="https://claude.com/claude-code">Claude Code</a> context window,
  prompt-cache temperature, and 5-hour / weekly usage limits at a glance.
</p>

<p align="center">
  <img src="docs/images/menubar.png" width="720" alt="The menu bar icon changes color as the prompt cache cools down">
</p>

<table align="center">
  <tr>
    <td valign="top"><img src="docs/images/panel.png" width="300" alt="Main panel: context, prompt cache, limits and other sessions"></td>
    <td valign="top"><img src="docs/images/settings.png" width="300" alt="Settings side of the panel"></td>
  </tr>
  <tr>
    <td align="center"><sub>Main panel</sub></td>
    <td align="center"><sub>Settings (the panel flips)</sub></td>
  </tr>
</table>

> The screenshots above use demo data (`CCMONITOR_DEMO=1`), not a real session.

## Features

- **Context window** – how full the current conversation is, with the model and token counts, plus the **compaction history** of the session (how many times it was compacted, when, automatic or manual, and tokens before → after).
- **Prompt cache temperature** – *warm* or *cold*, with the clock time and countdown until it cools down, what a cold restart would cost in tokens, and hit-rate / miss stats.
- **5-hour and weekly limits** – percentage used, with the exact reset time (including the weekday for the weekly limit) and a countdown.
- **A configurable menu bar item** – a mascot that changes color with the cache temperature (optional) plus the numbers you choose: cache time left, context %, and the 5-hour / weekly usage with time until reset. See [The menu bar item](#the-menu-bar-item).
- **Knows which session is open** – the context and cache tiles follow the Claude Code session you actually have open (including one you `--resume`d); after you `exit`, they give way to a "No active session" notice while the 5-hour and weekly limits stay.
- **Other sessions** – your other recent Claude Code sessions with something in them (empty ones are skipped, and the whole tile hides if none is left), each with its own cache temperature and time left. The cache info appears only for sessions that have run with the status line; the others just show their name and context %.
- **Native look** – Liquid Glass tiles on macOS 26+ (with a translucent-material fallback on older systems), floating over the system blur with no window frame.
- **Open at login** toggle, **English and Brazilian Portuguese** UI chosen automatically from your system language.

## The menu bar item

Open the **Settings** side of the panel to choose what is shown next to the mascot. Each item is a toggle:

| Item | Shows |
|---|---|
| **Cache (time left)** | Time until the prompt cache goes cold (`47m`), or `cold`. Always the first item. |
| **Context** | How full the context window is (`Ctx: 24%`). |
| **5 hours** | Usage and time until the limit resets (`5h: 38% ↻2h09`). |
| **Weekly** | Same for the weekly limit (`7d: 52% ↻3d3h`). |
| **Icon color by cache** | Colors the mascot by cache temperature (a separate option from the items above). |

With **more than one** item on, each gets a label (`Cache: 47m · Ctx: 24% · 5h: 38% ↻2h09 · 7d: 52% ↻3d3h`). With **only one**, just the value is shown (`47m`).

## Context is not cache

These are two different things and CCMonitor shows them separately:

| | What it is | What drives it |
|---|---|---|
| **Context** | How many tokens the conversation currently occupies in the model's window. | Grows with every message until the conversation is compacted. |
| **Prompt cache** | A server-side cache of the already-processed conversation prefix. | **Time.** Every message renews the cache window (1 h in the data I see); if you stay idle past it, the cache goes *cold*. |

A cold cache doesn't delete anything from your context. It just makes the next message re-process the whole conversation: slower and more expensive. The bigger your context, the more a cold restart costs, and that's the only link between the two.

The mascot color follows the cache: orange right after a message, then yellow → green → cyan → blue as the window runs out.

## Requirements

- macOS 14 or later (the glass effect needs macOS 26+; older versions fall back to a translucent material)
- Swift 5.9+ toolchain (Xcode or the Command Line Tools) to build
- [Claude Code](https://claude.com/claude-code)

> Developed and tested on a single machine (macOS 27, Swift 6.4). Other setups are untested.

## Install

```bash
git clone git@github.com:thiagotks2/ccmonitor.git
cd ccmonitor
scripts/package.sh --install   # builds the .app and copies it to ~/Applications
open ~/Applications/CCMonitor.app
```

`scripts/package.sh` without `--install` only produces `build/CCMonitor.app`. The app is ad-hoc signed, which is fine for running a build you made yourself. If macOS complains the first time, right-click the app and choose **Open**.

On first launch CCMonitor sets up Claude Code's status line for you (see below). Open the **Settings** side of the panel to turn on **Open at login**; macOS may ask you to approve it in *System Settings → General → Login Items*.

## How it works

Claude Code passes a JSON document to your configured **status line** command after each update. CCMonitor installs a tiny script as that command; the script saves the JSON and the app reads it. That JSON is where the context, prompt-cache and rate-limit data come from.

```
Claude Code ──status line JSON──▶ ~/.ccmonitor/statusline.sh ──▶ ~/.ccmonitor/sessions/<id>.json
Claude Code ──session transcripts─▶ ~/.claude/projects/*/<id>.jsonl   (compaction history, fallback context)
                                         │
                                  CCMonitor (polls every 3 s)
                                         │
                       menu bar item  +  floating glass panel
```

**What it touches on your machine**

- Reads `~/.claude/projects/**/*.jsonl` (session transcripts) and the files in `~/.ccmonitor/`.
- Looks at your own running processes (name, arguments and working directory — read-only, no commands are run) to tell which Claude Code sessions are open.
- Writes `~/.ccmonitor/` (the script and the captured JSON).
- Edits `~/.claude/settings.json` to set `statusLine` — **only** if you don't already have one, or if you choose to in the app. A backup is saved to `settings.json.bak-ccmonitor-<date>`.
- No network access. Everything stays local.

**If Claude Code isn't installed** (there is no `~/.claude` folder), the panel shows a "Claude Code not found" notice with the install command (`curl -fsSL https://claude.ai/install.sh | bash`, with a Copy button) and changes nothing. Once you install Claude Code, CCMonitor sets itself up on its own within a few seconds — no need to reopen it.

**If you already have a status line**, the panel shows a notice with the choices:

- **Combine** – keeps your status line: CCMonitor captures the data and then runs your command, so your terminal line is unchanged.
- **Replace** – uses CCMonitor's own line (your original `settings.json` is backed up).
- **Not now** – changes nothing; limits and cache data won't be available.

## Limitations

- **Unofficial and unaffiliated.** CCMonitor relies on fields in the status line JSON (`rate_limits`, `prompt_cache`, `context_window`) and on the transcript format. They aren't a documented public API and may change between Claude Code versions.
- **Data arrives per session update.** Limits and cache data appear after a Claude Code session (new or resumed) refreshes its status line. Sessions that never ran with the status line only get a context estimate from the transcript (assuming a 200k window unless the model id says otherwise).
- **No "when will it compact" prediction.** The auto-compact trigger isn't fixed — it depends on model, plan and version, and Claude Code doesn't expose it. CCMonitor only reports compactions that already happened.
- The cache and limit semantics shown here are my reading of the available data, not an official specification.

## Development

```bash
swift build -c release                  # compile
scripts/test.sh                         # run the test suite
scripts/package.sh                      # build/CCMonitor.app
swift scripts/make-icon.swift           # regenerate Resources/AppIcon.icns
swift scripts/make-menubar-strip.swift  # regenerate docs/images/menubar.png
scripts/make-screenshots.sh             # regenerate the panel/settings screenshots (demo mode)
scripts/codebase-symbols.sh             # compact inventory of files and symbols
```

Two environment variables help while developing:

- `CCMONITOR_DEMO=1` – shows fixed fake data (and a neutral backdrop behind the panel) so you can take clean screenshots. It never touches your settings or saved preferences.
- `CCMONITOR_DEBUG=1` – lets you drive the app from a shell: `notifyutil -p ccmonitor.toggle` opens/closes the panel and `notifyutil -p ccmonitor.flip` flips it. With it, `CCMONITOR_HOME=<dir>` points the status line setup at another home folder (e.g. an empty one, to simulate a Mac without Claude Code).

```
Sources/CCMonitor/
  Model/          plain data types (sessions, cache, limits, compaction)
  Data/           status line / transcript readers, process scan, status line installer
  Presentation/   localized text, durations, menu bar label, heat scale (pure, testable)
  Support/        paths, environment flags, preferences, L10n, demo data
  Views/          SwiftUI tiles, components, flip animation
  App/            AppDelegate, menu bar item, floating panel, composition root, mascot
  Store.swift     observable UI state (dependencies are injected)
Tests/CCMonitorTests/   Swift Testing suite
scripts/                package.sh, status line script, icon and image generators
```

Contributor/agent notes live in [`AGENTS.md`](AGENTS.md); `.agents/skills/` holds a codebase map and maintenance skills for AI coding agents. A Claude Code hook (`.claude/settings.json` → `scripts/hooks/remind-maintenance.sh`) reminds agents to keep the map and docs updated after editing code.

## Disclaimer

CCMonitor is an independent project and is not affiliated with or endorsed by Anthropic. "Claude" and "Claude Code" are trademarks of Anthropic. The pixel-monitor mascot and app icon are original artwork.
