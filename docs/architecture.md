# Architecture

```
Claude Code ──status line JSON──▶ ~/.ccmonitor/statusline.sh ──▶ ~/.ccmonitor/sessions/<id>.json
Claude Code ──session transcripts─▶ ~/.claude/projects/*/<id>.jsonl
                                          │
                                  DataSource.load()   (polled every 3 s by Store)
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

`AppDelegate.labelText` builds the text next to the mascot. Order: cache time left, context %, 5-hour (`used% ↻time to reset`), weekly. With more than one item on, each is prefixed by a label (`Cache:`, `Ctx:`, `5h:`, `7d:`); with one, only the value is shown. Durations come from `Dur.compact` (`3d3h`, `2h09`, `47m`). The mascot body color follows the cache temperature when `showCacheTemp` is on. Toggles live in `Store` (persisted in `UserDefaults`; the demo mode never writes them).

## Sessions

Claude Code's status line files never say a session ended, so CCMonitor checks which sessions are *open* (`LiveClaude`): it lists your processes whose executable/`argv[0]` is `claude` (ignoring `--chrome-native-host` and `claude mcp`), and reads each one's working directory and any `--resume <id>`. Each process marks the most recent session of that directory as live (or exactly the `--resume` one). The first live session feeds the main tiles; with none, a "No active session" tile replaces them and the limits remain.

Other sessions are listed with name, context % and — only when that session's status line JSON has a `prompt_cache` — its cache temperature and time left. Sessions that share a project name get the first 4 characters of the session id to tell them apart.

## UI

- `AppDelegate` owns the `NSStatusItem` and a borderless, transparent `NSPanel` (so only the glass tiles are visible), positioned under the status item.
- `Views.swift` holds the tiles. The panel has two faces (main / settings); `FlipContainer` rotates between them and only applies the 3D rotation while animating, so hit-testing is normal at rest.
- Strings go through `L.t("pt-BR", "en")` (`L10n.swift`).
