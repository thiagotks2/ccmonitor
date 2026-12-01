---
name: update-codebase-map
description: After ANY code change in this repo (Sources/, scripts/, Package.swift, data parsing, settings keys, env vars), update the codebase map skill `ccmonitor-codebase-map` in the same turn, before reporting the work as done. Use whenever files/types/functions are added, removed, renamed or change responsibility, or when a new gotcha is learned.
---

# Keep the codebase map current

The map at `.agents/skills/ccmonitor-codebase-map/SKILL.md` only saves tokens if it is accurate. A stale map is worse than none.

## When
Whenever you change code and any of these is true:
- a file or script was added / removed / renamed;
- a type, view, function or `@Published` property that appears in the map was added / removed / renamed / moved;
- a data field is read from the status line JSON or transcripts (data contract changed);
- a setting (UserDefaults key), environment variable, hook or script behavior changed;
- you learned a non-obvious gotcha that cost time.

Pure refactors inside a function body or visual tweaks usually need no map change — but do the check below anyway if unsure.

## How
1. Run `scripts/codebase-symbols.sh` (cheap) and compare with the **Files** table of the map.
2. Edit only the affected rows/sections of the map: files table, "Other files", "Where to change what", "Data contract", "Gotchas". Keep it terse; link by symbol name, **not line numbers** (they go stale).
3. If a new kind of task now has a clear entry point, add a row to "Where to change what".
4. Make sure statements stay true (re-grep a symbol if you renamed it). Remove entries for things that no longer exist.
5. Mention in your final answer that the map was updated (one line).

Then also check skill `update-docs-readme` — user-visible changes need README/docs updates too.
