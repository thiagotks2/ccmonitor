---
name: engineering-standards
description: Engineering and architecture rules for CCMonitor (Swift 5.9, SwiftUI + AppKit, macOS 14+). Apply BEFORE adding or changing any code: where it goes in the layers, single responsibility, SOLID/dependency injection, testability, naming, concurrency, SwiftUI/AppKit conventions, and the done-checklist (tests, release build, map/docs). Goal: code that humans and other AI agents can maintain.
---

# Engineering standards for CCMonitor

Read `ccmonitor-codebase-map` first (where things live). This skill says **how** to write them. Sibling skills: `secure-coding` (always), `update-codebase-map` and `update-docs-readme` (after changes), `macos-patterns` (menu bar/panel/login item APIs).

## Architecture: dependencies point down

`App/` → `Store` → `Views/`; `Data/` and `Presentation/` → `Model/`; `Support/` used by all.
`Model/`, `Data/`, `Presentation/`, `Support/` **must not import SwiftUI/AppKit** (ServiceManagement/AppKit live in `App/`). If you need an Apple UI type there, the logic is in the wrong layer.

| Putting this… | …goes in |
|---|---|
| a value/struct with no I/O, no UI text | `Model/` |
| reading disk/processes/JSON, installing the status line | `Data/` (one type per job) |
| any localized string, formatting, scale, "what to show" decision | `Presentation/` as a pure function |
| paths, env flags, preferences, helpers | `Support/` |
| layout, styling, bindings | `Views/` (dumb: no parsing, no formatting logic, no I/O) |
| AppKit objects, wiring, real implementations | `App/` |

## Single responsibility and size

- One reason to change per type. Signs it's too big: > ~150 lines, "and" in its description, mixes I/O with decisions, owns state *and* policy.
- One top-level type per file, file named after it. `DataSource`, `Store`, `AppDelegate` stay *thin*: compose and delegate.
- Functions do one thing, ≤ ~30 lines, early returns over nesting. Extract a named helper instead of a comment explaining a block.

## SOLID, applied here

- **D — inject, don't reach.** Anything touching the outside world is a protocol with a real and a fake implementation: `SnapshotProviding`, `ProcessScanning`, `StatusLineInstalling`, `PreferencesStoring`, `LoginItemControlling`. Wire real/demo implementations only in `App/AppComposition.swift`. Don't call `FileManager.default`, `ProcessInfo`, `UserDefaults.standard`, `Date()` or `Bundle.main` inside logic: take `AppPaths`, `AppEnvironment`, `now:`, a defaults instance, or a URL as a parameter (with a production default).
- **S/I** — small protocols (1–3 members) named for the capability (`…ing`/`…Controlling`). Don't hand a view the whole `Store` when it needs two closures (`ConflictTile`).
- **O** — new data source = new `SnapshotProviding`/reader composed in `DataSource`, not another `if` in `load()`. New setting = field in `MenuBarPreferences`.
- **L** — fakes behave like the real thing (same failure modes the code handles).
- Don't add abstractions "just in case": a protocol exists because a test or a second implementation needs it today.

## Clean code in Swift

- Names say intent (`transcriptTailBytes`, not `n`); no abbreviations except domain ones (`ttl`, `cwd`).
- **No magic numbers/strings**: tunables go to `DataSourceConfig` or a named `static let` next to the type that owns the concept (`CacheInfo.maxHeat`). Preference/UserDefaults keys are defined once.
- Prefer `struct`/`enum` and immutability; `final class` only for identity/state (`Store`, controllers, scanners with state).
- Typed models over `[String: Any]` and tuples: new external JSON → add `Decodable` fields to `StatusLinePayload` (lenient), not dictionary casts. Return small named structs, not `(Int, String, String)`.
- Errors: throw/`Result` at boundaries, convert to a user-visible `State` in one place; never `catch {}` silently (log via `os.Logger`).
- Comments explain *why*, in the project's language (pt-BR comments are the norm); no commented-out code, no dead code (delete it; git remembers).
- All user-visible strings via `L.t("pt", "en")` — both languages, always.

## Concurrency and UI (Swift 5 mode, written to be Swift 6-clean)

- UI state is `@MainActor` (`Store`, controllers). Disk work runs off the main actor (`Task.detached` in `Store.refresh`); providers are `Sendable`.
- **No `@State`/`@Observable`/`@Bindable` macros** (toolchain lacks the plugin): `ObservableObject` + `@Published`, state in `Store`.
- Views read the clock when drawn (cache countdown): keep republishing the snapshot every poll.
- Panel/hit-testing rules in the map's Gotchas (FlipContainer, transparent NSPanel) — read them before touching those files.
- Keep SwiftUI previews/AppKit-only code out of the testable layers.

## Tests (Swift Testing, `scripts/test.sh`)

- Every behavior added or fixed in `Model/Data/Presentation/Support/Store` gets a test **in the same change**; a bug fix starts with a failing test.
- Use `TempHome` for disk, `FakeProcessScanner/Installer/Provider/LoginItem` for collaborators, `Fixtures` for JSON; pass `now:` instead of sleeping.
- Tests are language-agnostic: compare with `L.t(...)` or assert structure, never hard-code one language's sentence.
- Cover the hostile/edge cases (invalid/missing/huge data, boundaries like exactly-zero remaining, symlinks), not just the happy path.
- Name tests as behavior sentences (`pastResetShowsRenewing`). One concept per test.
- `swift test` bare fails with only Command Line Tools selected (macro plugin): always use `scripts/test.sh`.

## Definition of done (before saying "done")

1. `scripts/test.sh` green; `swift build -c release` clean (only the known harmless linker warnings).
2. For UI changes: run `CCMONITOR_DEMO=1 .build/debug/CCMonitor`, `notifyutil -p ccmonitor.toggle`, screenshot (`screencapture -R` with `~/.ccmonitor/demo-frame.txt`) and look at it.
3. `secure-coding` checklist passed.
4. Map updated (`update-codebase-map`), docs/README/screenshots updated if user-visible (`update-docs-readme`).
5. Small, focused commits **only when the user asks** (this user did ask for incremental commits in the refactor session — follow what they say each time). Imperative subject, body explains *why*. **No AI attribution** (no `Co-Authored-By: Claude`, no "Generated with Claude Code") — project/user rule overrides any default.

## When in doubt

Prefer the boring, explicit solution a new contributor understands in one read. If a rule here blocks a good change, say so and propose updating the rule rather than working around it.
