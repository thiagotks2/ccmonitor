---
name: ccmonitor-codebase-map
description: Map of the CCMonitor codebase (files, responsibilities, data flow, where to change what, gotchas). Read this FIRST before searching or reading source files in this repo, to find the right file with few tokens. Use for any task touching CCMonitor code, scripts, data parsing, UI tiles, menu bar item, status line, or docs.
---

# CCMonitor codebase map

macOS menu bar app (Swift 5.9 package, SwiftUI + AppKit, macOS 14+, **no dependencies**) that shows Claude Code's context window, prompt-cache temperature, compaction history and 5h/weekly limits. ~2k lines of app code + a Swift Testing suite (`Tests/CCMonitorTests`).
Keep this map current: see skill `update-codebase-map`. How to write code here: `engineering-standards`; security rules: `secure-coding`. Quick re-inventory: `scripts/codebase-symbols.sh`.

## Data flow

```
Claude Code ─status line JSON─▶ scripts/statusline-capture.sh (installed as ~/.ccmonitor/statusline.sh)
                                  └▶ ~/.ccmonitor/sessions/<id>.json (+ latest.json)
Claude Code ─transcripts───────▶ ~/.claude/projects/*/<id>.jsonl
              DataSource.load() ◀── polled every 3 s by Store ──▶ Snapshot ──▶ AppDelegate (menu bar) + PopoverView (panel)
```

## Files (Sources/CCMonitor/) — layered: Model → Data → Presentation → Views, composed in App

| Folder / file | Responsibility | Key symbols |
|---|---|---|
| `Model/` | Pure data types, **no I/O and no UI text** (one per file) | `Limit`, `CacheInfo` (warm/cold math, `remaining(at:)`/`isWarm(at:)`/`fraction(at:)`/`heatPercent(at:)`, `parseTTL`), `Compaction`, `SessionInfo`, `Snapshot` (`active` = newest *live* session or nil; `others` = non-active with context > 0, max 3), `Model.pretty` (model id → "Sonnet 5.5") |
| `Data/` | Everything that reads the outside world, split by job, behind protocols | `SnapshotProviding` (+ `DemoSnapshotProvider`), `DataSource` (only composes), `StatusLinePayload` (Codable, lenient, + `EpochDate`; maps to `Limit`/`CacheInfo`), `StatusLineReader` (`~/.ccmonitor/sessions`), `TranscriptReader` (`lastUsage`, fallback sessions, `transcriptURL`), `CompactionScanner` (incremental `compact_boundary` scan, lock), `LiveSessionMarker` (marks `live` using a `ProcessScanning`), `LiveGrace` (keeps a session live for `DataSourceConfig.liveGrace` = 8 s after the last scan that saw it, so transient scan failures don't flash "no active session"), `ProcessScanning`/`ClaudeProcess`, `SystemProcessScanner` (libproc/sysctl; `argv[0]`/exec path = `claude`, never match `proc_name` — the native binary's is the *version*), `StatusLineInstaller` (+ `StatusLineInstalling`; `State`, `Resolution`), `DataSourceConfig` (ages, windows, byte sizes) |
| `Presentation/` | Pure, localized text/formatting; clock injectable (`now:`) | `Dur` (`compact` for the menu bar "3d3h"/"2h09"/"47m", `readable` for tiles), `CacheInfo+Text` (label, expiryLine, costLine, statsLine), `LimitText` (resetText/detail), `CompactionText`, `StatusLineHint`, `DateText.clock`, `MenuBarLabel.text(snapshot, prefs)` (order Cache, Ctx, 5h, 7d; labels only when >1 item), `HeatScale.hue` |
| `Support/` | Cross-cutting | `AppPaths` (all paths from one `home`), `AppEnvironment` (`CCMONITOR_DEMO/DEBUG/HOME`, read once), `FS`/`ISODate`, `Preferences` (`MenuBarPreferences`, `PreferencesStoring`, `UserDefaultsPreferences`, `InMemoryPreferences`), `LoginItemControlling`, `RepeatingTask` (the 3 s poll), `DemoData` (`Snapshot.demo()`), `L10n` (`L.t("pt","en")`) |
| `Store.swift` | `ObservableObject` UI state; **receives** provider/installer/preferences/login item; no timer, no disk | `snapshot`, `statusLine`, `statusLineDismissed`, `menuBar` (persisted on change), `flipped`, `launchAtLogin`, `refresh() async`, `resolveStatusLine`, `dismissStatusLine`, `setLaunchAtLogin` |
| `App/` | AppKit/ServiceManagement glue | `main.swift` (AppKit entry, no SwiftUI `App`), `AppDelegate` (wiring only), `AppComposition.makeServices(env)` (real vs demo implementations, starts polling), `MenuBarController` (`NSStatusItem`, mascot + text), `PanelController` (+ `FloatingPanel`: show/hide/position/close-on-outside-click), `DemoStaging` (screenshot backdrop/frame), `DebugHooks` (`notifyutil` hooks), `SMLoginItem`, `Mascot` (pixel grid + menu bar `NSImage`; same grid as `scripts/make-icon.swift` and `make-menubar-strip.swift` — keep the three in sync) |
| `Views/` | SwiftUI only | `PopoverView` (front) + `SettingsFace` (back) + `Store.flip()`; `Components/` (`GlassTile`, `IconBadge`, `HeatSlider`, `MeterRow`, `Caption`, `PillButton`, `ToggleRow`, `FlipContainer`, `heatColor`); `Tiles/` (`ContextTile`, `CacheTile`, `NoSessionTile` (reload button), `LimitsTile`, `SessionsTile`, `ConflictTile` (closures, not Store), `NoClaudeCodeTile`) |

## Other files

- `scripts/package.sh [--install]` → `build/CCMonitor.app` (Info.plist, icon, embeds `statusline.sh`, ad-hoc codesign; bundle id `io.github.thiagotks2.ccmonitor`).
- `scripts/statusline-capture.sh` – the status line command; runs `~/.ccmonitor/chain-command` if the user chose "Combine".
- `scripts/make-icon.swift` → `Resources/AppIcon.icns`; `scripts/make-menubar-strip.swift` → `docs/images/menubar.png`; `scripts/make-screenshots.sh` → `docs/images/panel.png` + `settings.png` (demo mode); `scripts/codebase-symbols.sh` – symbol inventory; `scripts/hooks/remind-maintenance.sh` – PostToolUse hook (registered in `.claude/settings.json`) that reminds to update the map/docs after editing `Sources/`, `scripts/` or `Package.swift`.
- `docs/architecture.md`, `docs/statusline.md`, `README.md` (English, public), `AGENTS.md` (agent rules; `CLAUDE.md` is a symlink to it).
- `.agents/skills/` – our skills are versioned (incl. `deploy-local-app`: reinstall + relaunch after code changes); `macos-patterns` is third-party and git-ignored (`npx skills add fayazara/macos-app-skills`). `.claude/agents` and `.claude/skills` are symlinks into `.agents/`.

## Where to change what

| Task | Go to |
|---|---|
| New number/field from the status line JSON | `Data/StatusLinePayload.swift` (field + mapping) → type in `Model/` → `StatusLineReader` if it feeds a session → tile in `Views/Tiles/` → `Snapshot.demo()` → a test in `StatusLinePayloadTests`/`StatusLineReaderTests` |
| New tile or row in the panel | `Views/Tiles/` (new struct) → add to `PopoverView.frontFace`; put its text logic in `Presentation/` and test it |
| New setting / menu bar option | `MenuBarPreferences` (+ `UserDefaultsPreferences` keys) → `SettingsFace` (`ToggleRow`) → consumer (`MenuBarLabel`, `MenuBarController`) |
| Menu bar text / icon | `Presentation/MenuBarLabel.swift`, `Dur.compact`, `App/MenuBarController.swift`, `App/Mascot.swift` |
| Color / temperature scale | `Presentation/HeatScale.swift` (+ `Views/Components/HeatColor.swift`); `CacheInfo.maxHeat/coolingFraction`; `scripts/make-menubar-strip.swift` copies the scale (keep in sync) |
| Panel position/behavior (open, close, focus) | `App/PanelController.swift` |
| Status line setup / conflicts | `Data/StatusLineInstaller.swift`, `Views/Tiles/ConflictTile.swift`, `scripts/statusline-capture.sh` |
| Which sessions count as open | `Data/SystemProcessScanner.swift` (detection) / `Data/LiveSessionMarker.swift` (matching rule) |
| Strings / languages | `L.t(...)` at the use site (`Support/L10n.swift` only picks the language) |
| Compaction info | `Data/CompactionScanner.swift`, `Model/Compaction.swift`, `Presentation/CompactionText.swift` |
| Limits (ages, window sizes, byte sizes) | `Data/DataSourceConfig.swift` |
| New data source / fake for a test | implement `SnapshotProviding` / `ProcessScanning` / `StatusLineInstalling` / `PreferencesStoring` / `LoginItemControlling`; wire it in `App/AppComposition.swift` |

## Tests

`scripts/test.sh` (Swift Testing, `@testable import CCMonitor`; ~129 tests). Plain `swift test` fails with only the Command Line Tools selected (macro plugin not found) — the script points at Xcode's plugin without `sudo xcode-select`. Fakes and fixtures are in `Tests/CCMonitorTests/TestSupport.swift` (`TempHome` = isolated home dir, `FakeProcessScanner/Installer/Provider/LoginItem`, `Fixtures`). Tests are language-agnostic (they compare against `L.t(...)`), so they pass in pt-BR and en. Rule: logic that can be tested without AppKit/SwiftUI belongs in `Model/`, `Data/`, `Presentation/` or `Support/`, not in a view or controller.

## Data contract (observed, undocumented → may change)

- Status line JSON: `session_id`, `transcript_path`, `cwd`, `workspace.current_dir`, `model.display_name`, `context_window{used_percentage, context_window_size}`, `rate_limits{five_hour,seven_day}{used_percentage, resets_at (epoch s)}`, `prompt_cache{warm, ttl ("1h"), expires_at (epoch s), hit_ratio, misses, last_miss_cause, requests, recache_tokens_if_cold}`.
- Transcript lines: `message.usage` (input/cache tokens), `cwd`, `system` records with `subtype: compact_boundary` and `compactMetadata{trigger, preTokens, postTokens}`.
- Outside the repo: `~/.ccmonitor/{statusline.sh, chain-command, latest.json, sessions/, demo-frame.txt, debug-click}`, `~/.claude/settings.json` (+ `.bak-ccmonitor`). UserDefaults keys: `showContext`, `showFiveHour`, `showWeekly`, `showCache` (time left in the menu bar), `showCacheTemp` (mascot color), `statusLineDismissed`.

## Gotchas (learned the hard way)

- **Status line fields change shape**: `prompt_cache.last_miss_cause` went from string to `{"causes":[...]}`; a strict decoder dropped the whole cache (gray dot, no temperature). Every `StatusLinePayload` field is decoded leniently (`c.lenient`) — keep it that way for new fields.

- **No `@State` / `@Observable` / `@Bindable` macros**: this toolchain lacks the SwiftUIMacros plugin (build error). Use `ObservableObject` + `@Published` (state lives in `Store`).
- **Views read the clock when they draw** (cache countdown): `Store.refresh()` republishes the snapshot every 3 s on purpose, even if equal — do not add an "only if changed" check.
- **Hit-testing & 3D**: `FlipContainer` applies `rotation3DEffect` only while animating (angle ≠ 0/180); at rest faces are untransformed, otherwise controls on the back are untouchable. The **front dictates the size**; the back is an `.overlay` — never give the back `maxHeight: .infinity` outside an overlay (panel grows to 4000 pt).
- Panel is a transparent `NSPanel`; only `glassTile()` surfaces are visible. Closing: global mouse monitor, `Esc`, `didResignActive`. Don't close on `didResignKey` (closes instantly on open).
- Fixed fallback context window is 200k; real size comes from the status line.
- The agent can't edit `~/.claude/settings.json` (permission classifier denies); the app does it itself via `StatusLineInstaller`.
- zsh arrays are 1-indexed; `read` without trailing newline returns non-zero under `set -e`.
- `swift build` prints harmless linker warnings about `/Library/Developer/CommandLineTools` paths.
- Can't simulate real mouse clicks (Accessibility denied) → use `CCMONITOR_DEBUG=1` hooks: `notifyutil -p ccmonitor.toggle|flip|click`, and `CCMONITOR_DEMO=1` for fake data + `screencapture` (no extra permission needed).
- Public repo: never put personal data, absolute home paths, emails or company domains in tracked files. Don't commit/push unless the user asks; never add AI attribution to commits.

## Token-saving tips

- Start from this map; files are small (the largest is `Data/StatusLineInstaller.swift`/`App/PanelController.swift`, ~110 lines) — just read the one you need.
- Don't read `.build/`, `build/`, `Resources/*.icns` or `docs/images/*.png` unless the task is about them (images are large).
- `docs/*` and `README.md` are summaries of this code; don't read them to learn the code.

- Security notes: `~/.ccmonitor` is 700 / files 600 (script uses `umask 077`, installer re-applies); `session_id` is sanitized before becoming a filename; each settings.json change makes a dated backup `settings.json.bak-ccmonitor-<date>`.
- No Claude Code (`~/.claude` missing): `StatusLineInstaller.State.noClaudeCode` → `NoClaudeCodeTile` (Views.swift); `Store.refresh()` retries install every poll while in that state. `CCMONITOR_HOME` (debug only) overrides the home for *everything* (`AppPaths`: installer and data), via `AppEnvironment`.
- Session liveness: files from the status line never say a session ended (`exit`), so "active" = a `claude` process exists in the session cwd (`SystemProcessScanner` + `LiveSessionMarker`). No live session → context/cache tiles and menu bar ctx/cache items disappear, limits stay. Sessions with 0 context never appear under "Other sessions" (and don't take one of the 3 slots); an empty list hides the tile.
