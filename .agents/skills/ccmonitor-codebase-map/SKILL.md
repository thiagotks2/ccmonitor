---
name: ccmonitor-codebase-map
description: Map of the CCMonitor codebase (files, responsibilities, data flow, where to change what, gotchas). Read this FIRST before searching or reading source files in this repo, to find the right file with few tokens. Use for any task touching CCMonitor code, scripts, data parsing, UI tiles, menu bar item, status line, or docs.
---

# CCMonitor codebase map

macOS menu bar app (Swift 5.9 package, SwiftUI + AppKit, macOS 14+, **no dependencies**) that shows Claude Code's context window, prompt-cache temperature, compaction history and 5h/weekly limits. ~1.2k lines total.
Keep this map current: see skill `update-codebase-map`. Quick re-inventory: `scripts/codebase-symbols.sh`.

## Data flow

```
Claude Code ─status line JSON─▶ scripts/statusline-capture.sh (installed as ~/.ccmonitor/statusline.sh)
                                  └▶ ~/.ccmonitor/sessions/<id>.json (+ latest.json)
Claude Code ─transcripts───────▶ ~/.claude/projects/*/<id>.jsonl
              DataSource.load() ◀── polled every 3 s by Store ──▶ Snapshot ──▶ AppDelegate (menu bar) + PopoverView (panel)
```

## Files (Sources/CCMonitor/)

| File | Responsibility | Key symbols |
|---|---|---|
| `main.swift` | AppKit entry (no SwiftUI `App`, avoids empty windows on reopen) | `MainActor.assumeIsolated { … app.run() }` |
| `AppDelegate.swift` | `NSStatusItem` (mascot + text), borderless transparent `NSPanel`, show/hide/position, reopen handler, demo backdrop, debug hooks | `FloatingPanel`, `AppDelegate`: `applicationDidFinishLaunching`, `refresh`, `show/hide/reposition`, `labelText` (menu bar text; order: Cache, Ctx, 5h, 7d; labels like `Cache:` only when more than one item is on, a single item shows just the value), `showDemoBackdrop`, `writeDemoFrame`, `debugClick` |
| `Store.swift` | `ObservableObject` app state: snapshot (3 s timer), prefs (persisted in UserDefaults), flip state, login item, status line state | `Store`: `snapshot`, `statusLine`, `statusLineDismissed`, `showContext/showFiveHour/showWeekly/showCache/showCacheTemp`, `flipped`, `launchAtLogin`, `Store.save` (prefs write; skipped in demo mode), `resolveStatusLine`, `setLaunchAtLogin`, `Store.demo` |
| `Model.swift` | Pure data types + formatting | `Limit`, `CacheInfo` (warm/cold, `fraction`, `heatPercent`, `label`, `expiryLine`, `costLine`, `statsLine`, `shortText`, `duration`), `Compaction`, `SessionInfo` (`cwd`, `live`), `Snapshot` (`active` = newest *live* session or nil; `others` = non-active with context > 0, max 3) (+ `Snapshot.demo()`), `Dur.compact` (menu bar durations "3d3h"/"2h09"/"47m"), `Heat` (legacy fill labels), `Model.pretty` (model id → "Sonnet 5.5") |
| `LiveClaude.swift` | Which Claude Code sessions are open right now: scans user processes with libproc/sysctl (no spawn): `argv[0]`/exec path = `claude` (the native binary's `proc_name` is the *version*, e.g. "2.1.334" — never match on it), skips `--chrome-native-host` and `claude mcp`, reads each process `cwd` and `--resume <uuid>` | `LiveClaude.scan()`, `normalized` |
| `DataSource.swift` | Reads status line JSONs + transcripts → `Snapshot`; marks sessions `live` | `load()`, `markLive` (each `claude` process covers the newest session of its cwd, or exactly `--resume <id>`), `cacheInfo`, `limit`, `lastUsage` (fallback context from transcript), `compaction(sid:)` (incremental scan of `compact_boundary`, cached per file offset), `transcriptURL` |
| `StatusLineInstaller.swift` | Sets `statusLine` in `~/.claude/settings.json`; copies script; combine/replace flow | `install(resolution:)`, `State`, `Resolution` |
| `Views.swift` | All SwiftUI: heat color scale, glass tiles, rows, flip container, popover | `heatColor`, `GlassTile`/`.glassTile()`, `IconBadge`, `HeatSlider`, `MeterRow`, `ContextTile`, `CacheTile`, `NoSessionTile` (shown instead of both when there is no live session), `LimitsTile`, `SessionsTile`, `ConflictTile`, `PillButton`, `ToggleRow`, `FlipContainer`, `PopoverView` (`frontFace`/`backFace`), `limitDetail`, `compactionText`, `limitsHint`, `resetText`, `caption` |
| `Mascot.swift` | Pixel monitor grid (X frame/stand, d screen, E eyes; same grid as `scripts/make-icon.swift` and `make-menubar-strip.swift` — keep the three in sync) + menu bar `NSImage` (frame/stand/eyes color = cache temperature, screen dark) | `Mascot.menuBarImage(body:)` |
| `L10n.swift` | Language: pt-* → Portuguese else English | `L.t("pt", "en")` — **all user-visible strings go through it** |

## Other files

- `scripts/package.sh [--install]` → `build/CCMonitor.app` (Info.plist, icon, embeds `statusline.sh`, ad-hoc codesign; bundle id `io.github.thiagotks2.ccmonitor`).
- `scripts/statusline-capture.sh` – the status line command; runs `~/.ccmonitor/chain-command` if the user chose "Combine".
- `scripts/make-icon.swift` → `Resources/AppIcon.icns`; `scripts/make-menubar-strip.swift` → `docs/images/menubar.png`; `scripts/make-screenshots.sh` → `docs/images/panel.png` + `settings.png` (demo mode); `scripts/codebase-symbols.sh` – symbol inventory; `scripts/hooks/remind-maintenance.sh` – PostToolUse hook (registered in `.claude/settings.json`) that reminds to update the map/docs after editing `Sources/`, `scripts/` or `Package.swift`.
- `docs/architecture.md`, `docs/statusline.md`, `README.md` (English, public), `AGENTS.md` (agent rules; `CLAUDE.md` is a symlink to it).
- `.agents/skills/` – our skills are versioned; `macos-patterns` is third-party and git-ignored (`npx skills add fayazara/macos-app-skills`). `.claude/agents` and `.claude/skills` are symlinks into `.agents/`.

## Where to change what

| Task | Go to |
|---|---|
| New number/field from the status line JSON | `DataSource.load` (+ parse helper) → type in `Model.swift` → tile in `Views.swift` → `Snapshot.demo()` |
| New tile or row in the panel | `Views.swift` (new struct) → add to `PopoverView.frontFace` |
| New setting / menu bar option | `Store.swift` (persisted `@Published`) → `PopoverView.backFace` (`ToggleRow`) → consumer (`AppDelegate.refresh/labelText`) |
| Menu bar text / icon | `AppDelegate.refresh`, `labelText`, `Dur.compact` (Model.swift), `Mascot.swift`; the toggles are in `PopoverView.backFace` |
| Color / temperature scale | `Views.swift: heatColor`; `CacheInfo.heatPercent/label` in `Model.swift`; `scripts/make-menubar-strip.swift` copies the scale (keep in sync) |
| Panel position/behavior (open, close, focus) | `AppDelegate.show/hide/reposition` |
| Status line setup / conflicts | `StatusLineInstaller.swift`, `ConflictTile`, `scripts/statusline-capture.sh` |
| Strings / languages | `L.t(...)` at the use site (`L10n.swift` only picks the language) |
| Compaction info | `DataSource.compaction`, `Compaction`, `compactionText` |

## Data contract (observed, undocumented → may change)

- Status line JSON: `session_id`, `transcript_path`, `cwd`, `workspace.current_dir`, `model.display_name`, `context_window{used_percentage, context_window_size}`, `rate_limits{five_hour,seven_day}{used_percentage, resets_at (epoch s)}`, `prompt_cache{warm, ttl ("1h"), expires_at (epoch s), hit_ratio, misses, last_miss_cause, requests, recache_tokens_if_cold}`.
- Transcript lines: `message.usage` (input/cache tokens), `cwd`, `system` records with `subtype: compact_boundary` and `compactMetadata{trigger, preTokens, postTokens}`.
- Outside the repo: `~/.ccmonitor/{statusline.sh, chain-command, latest.json, sessions/, demo-frame.txt, debug-click}`, `~/.claude/settings.json` (+ `.bak-ccmonitor`). UserDefaults keys: `showContext`, `showFiveHour`, `showWeekly`, `showCache` (time left in the menu bar), `showCacheTemp` (mascot color), `statusLineDismissed`.

## Gotchas (learned the hard way)

- **No `@State` / `@Observable` / `@Bindable` macros**: this toolchain lacks the SwiftUIMacros plugin (build error). Use `ObservableObject` + `@Published` (state lives in `Store`).
- **Hit-testing & 3D**: `FlipContainer` applies `rotation3DEffect` only while animating (angle ≠ 0/180); at rest faces are untransformed, otherwise controls on the back are untouchable. The **front dictates the size**; the back is an `.overlay` — never give the back `maxHeight: .infinity` outside an overlay (panel grows to 4000 pt).
- Panel is a transparent `NSPanel`; only `glassTile()` surfaces are visible. Closing: global mouse monitor, `Esc`, `didResignActive`. Don't close on `didResignKey` (closes instantly on open).
- Fixed fallback context window is 200k; real size comes from the status line.
- The agent can't edit `~/.claude/settings.json` (permission classifier denies); the app does it itself via `StatusLineInstaller`.
- zsh arrays are 1-indexed; `read` without trailing newline returns non-zero under `set -e`.
- `swift build` prints harmless linker warnings about `/Library/Developer/CommandLineTools` paths.
- Can't simulate real mouse clicks (Accessibility denied) → use `CCMONITOR_DEBUG=1` hooks: `notifyutil -p ccmonitor.toggle|flip|click`, and `CCMONITOR_DEMO=1` for fake data + `screencapture` (no extra permission needed).
- Public repo: never put personal data, absolute home paths, emails or company domains in tracked files. Don't commit/push unless the user asks; never add AI attribution to commits.

## Token-saving tips

- Start from this map; use `grep -n "struct Name" Sources/CCMonitor/Views.swift` then `Read` with `offset/limit` (Views.swift is the largest file, ~350 lines).
- Don't read `.build/`, `build/`, `Resources/*.icns` or `docs/images/*.png` unless the task is about them (images are large).
- `docs/*` and `README.md` are summaries of this code; don't read them to learn the code.

- Security notes: `~/.ccmonitor` is 700 / files 600 (script uses `umask 077`, installer re-applies); `session_id` is sanitized before becoming a filename; each settings.json change makes a dated backup `settings.json.bak-ccmonitor-<date>`.
- No Claude Code (`~/.claude` missing): `StatusLineInstaller.State.noClaudeCode` → `NoClaudeCodeTile` (Views.swift); `Store.refresh` retries install every poll while in that state. `CCMONITOR_HOME` (debug only) overrides the home used by the installer.
- Session liveness: files from the status line never say a session ended (`exit`), so "active" = a `claude` process exists in the session cwd (`LiveClaude`). No live session → context/cache tiles and menu bar ctx/cache items disappear, limits stay. Sessions with 0 context never appear under "Other sessions" (and don't take one of the 3 slots); an empty list hides the tile.
