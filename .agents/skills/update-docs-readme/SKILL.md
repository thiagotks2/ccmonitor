---
name: update-docs-readme
description: Whenever a new user-visible feature, setting, option, data source, environment variable, install step or limitation appears or changes in CCMonitor, update README.md (English, public), docs/, AGENTS.md and the screenshots in the same turn. Use after implementing or changing any feature, before reporting the work as done.
---

# Keep README and docs current

The repo is public. `README.md` is the front page; it must describe what the app does **today**.

## When
- A feature/tile/option/setting is added, removed or changes behavior.
- A new data source or file the app reads/writes, or a new permission/side effect.
- Install, build, env var, script or dev-workflow changes.
- A limitation is discovered or removed.

## What to update
1. **`README.md`** (English only): *Features*, *Context is not cache* (if semantics change), *How it works* / "What it touches", *Limitations*, *Development* (scripts, env vars, structure). Keep claims honest: state only what was observed; mark unverified things as such.
2. **`docs/architecture.md`** (data sources, temperature rules, UI structure) and **`docs/statusline.md`** (status line setup/combine/replace) when relevant.
3. **`AGENTS.md`** (commands, rules) when workflow or conventions change.
4. **Strings**: every new user-visible string must have both languages via `L.t("pt-BR", "English")`.
5. **Demo data**: if the UI changed, make `Snapshot.demo()` (`Model.swift`) exercise the new feature so screenshots show it.
6. **Screenshots**: if the panel/settings UI changed, run `scripts/make-screenshots.sh` (English demo mode → `docs/images/panel.png`, `settings.png`; it relaunches the real app) and **look at the images** before finishing. If the mascot or the color scale changed, run `swift scripts/make-menubar-strip.swift` (it copies the scale from `Views.swift: heatColor` — keep both in sync).
7. Update the codebase map too (skill `update-codebase-map`).

## Rules
- No personal data, absolute home paths, emails or company domains in any tracked file or image (demo mode exists so screenshots never show real sessions).
- Don't commit or push unless the user asks; never add AI attribution to commit messages or PR descriptions.
- In the final answer, list in one line which docs/screenshots you updated.
