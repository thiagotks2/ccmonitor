# Architecture

```
Claude Code ──status line JSON──▶ ~/.ccmonitor/statusline.sh ──▶ ~/.ccmonitor/sessions/<id>.json
Claude Code ──session transcripts─▶ ~/.claude/projects/*/<id>.jsonl
                                          │
                                  DataSource.load()   (polled every 3 s by Store.refresh)
                                          │
                  NSStatusItem (mascot + text)  +  NSPanel hosting SwiftUI tiles
```

## Data

| Value | Source |
|---|---|
| Context % and window size | `context_window.used_percentage` / `context_window_size` (status line). Fallback: sum of `input + cache_creation + cache_read` tokens of the last assistant message in the transcript, assuming a 200k window. |
| 5-hour / weekly limits | `rate_limits.five_hour` / `rate_limits.seven_day` (`used_percentage`, `resets_at`). |
| Prompt cache | `prompt_cache` (`expires_at`, `ttl`, `hit_ratio`, `misses`, `last_miss_cause`, `recache_tokens_if_cold`). Warm while `expires_at` is in the future; computed locally so it keeps counting down between status line updates. |
| Compaction history | `system` records with `subtype: compact_boundary` in the transcript (`compactMetadata.trigger/preTokens/postTokens`). Scanned incrementally (only bytes appended since the last pass). |

## Temperature

Context fill and cache temperature are separate. The cache temperature (`CacheInfo`) is `fraction = remaining / ttl` mapped onto a blue → cyan → green → yellow → orange color scale (`heatColor`). The label is *warm* until 20 % of the window is left, then *cooling*, then *cold* once expired.

## Menu bar item

`MenuBarLabel.text` (a pure function of the snapshot and the menu bar preferences) builds the text next to the mascot. Order: cache time left, context %, 5-hour (`used% ↻time to reset`), weekly. With more than one item on, each is prefixed by a label (`Cache:`, `Ctx:`, `5h:`, `7d:`); with one, only the value is shown. Durations come from `Dur.compact` (`3d3h`, `2h09`, `47m`). The mascot body color follows the cache temperature when `showCacheTemp` is on. Toggles are `MenuBarPreferences` held by `Store` and persisted through `PreferencesStoring` (`UserDefaults`; the demo mode uses an in-memory implementation and never writes them).

## Sessions

Claude Code's status line files never say a session ended, so CCMonitor checks which sessions are *open* (`SystemProcessScanner` finds the processes, `LiveSessionMarker` matches them to sessions): it lists your processes whose executable/`argv[0]` is `claude` (ignoring `--chrome-native-host` and `claude mcp`), and reads each one's working directory and any `--resume <id>`. Each process marks the most recent session of that directory as live (or exactly the `--resume` one). The first live session feeds the main tiles; with none, a "No active session" tile replaces them and the limits remain.

Other sessions are listed with name, context % and — only when that session's status line JSON has a `prompt_cache` — its cache temperature and time left. Sessions that share a project name get the first 4 characters of the session id to tell them apart.

## Layers

Dependencies point downward; nothing in `Model/`, `Data/` or `Presentation/` imports SwiftUI or AppKit.

```
App/ (AppDelegate, controllers, composition)  ──▶  Store  ──▶  Views/
                       │                              │
                       ▼                              ▼
              Data/ (readers, installer)        Presentation/ (text, scales)
                       │                              │
                       └────────────▶ Model/ ◀────────┘          Support/ (paths, env, prefs) used by all
```

- **`Data/`** — `DataSource` only composes `StatusLineReader`, `TranscriptReader`, `CompactionScanner` and `LiveSessionMarker`. The status line JSON is decoded with `Codable` (`StatusLinePayload`), tolerant to missing or mistyped fields. Every outside dependency sits behind a protocol: `ProcessScanning`, `SnapshotProviding`, `StatusLineInstalling`, `PreferencesStoring`, `LoginItemControlling`.
- **`Store`** receives those protocols in its initializer and holds only UI state. `AppComposition` is the one place that picks real or demo implementations (`CCMONITOR_DEMO=1` swaps in fake data and in-memory preferences instead of branching on a flag).
- **Paths and environment** come from `AppPaths` (everything derives from one home folder) and `AppEnvironment` (the `CCMONITOR_*` variables, read once), so tests run against a temporary home.

## Tests

`scripts/test.sh` runs the Swift Testing suite in `Tests/CCMonitorTests` (model math, JSON decoding, readers against a temporary home, compaction scanning, liveness matching, installer, `Store` with fakes, text formatting).

## UI

- `MenuBarController` owns the `NSStatusItem`; `PanelController` owns the borderless, transparent `NSPanel` (so only the glass tiles are visible), positioned under the status item. `AppDelegate` only wires them.
- `Views/` holds the tiles (`Tiles/`), shared pieces (`Components/`) and `PopoverView`/`SettingsFace`. The panel has two faces (main / settings); `FlipContainer` rotates between them and only applies the 3D rotation while animating, so hit-testing is normal at rest.
- Strings go through `L.t("pt-BR", "en")` (`L10n.swift`).
