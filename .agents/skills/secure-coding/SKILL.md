---
name: secure-coding
description: Security rules for CCMonitor. Apply BEFORE writing or changing any code that reads/writes files, parses external data (status line JSON, transcripts, settings.json), touches processes, shell scripts, UserDefaults, logging, packaging/signing, or anything in a public file. Also use when reviewing a diff for security. CCMonitor handles private data (Claude Code transcripts, usage) and edits the user's ~/.claude/settings.json, so mistakes here leak data or break the user's setup.
---

# Secure coding in CCMonitor

The app is local-only, has no dependencies and no network. Keep it that way: the smallest attack surface is the one you never add. Treat everything read from disk as **untrusted input** (another tool wrote it, and so could something malicious).

## Hard rules

1. **No network, no new dependencies.** No `URLSession`, telemetry, update checks, or SwiftPM packages without the user explicitly asking. (`NoClaudeCodeTile` only *links* to a URL the user clicks.)
2. **No process spawning for data.** Detect processes with libproc/sysctl (`SystemProcessScanner`), never `Process`/`/bin/sh -c` with data-derived strings. If a subprocess is truly unavoidable: absolute executable path, argument array, never a string built from file contents.
3. **Private by default on disk.** `~/.ccmonitor` is `0700`, files `0600` (`umask 077` in the script, `StatusLineInstaller` re-applies). Any new file or directory under it must follow this; new writers use `.atomic`.
4. **Never trust a path or an id from data.** `session_id` becomes a file name only after `tr -cd 'A-Za-z0-9_-'` (see `statusline-capture.sh`). New code that turns data into a path must sanitize it, never concatenate `..`/`/`. Compare directories with `FS.normalized` (resolves symlinks). All paths come from `AppPaths`, none hard-coded to a real home.
5. **Parse leniently, fail closed, never crash.** External JSON goes through `Codable` with the `lenient` helpers (`StatusLinePayload`) or `try?`; no force-unwrap (`!`), no `fatalError`, no unchecked array indexing on parsed data. A bad file means "skip it", not a crash or a half-applied state.
6. **Bound the work.** Reading transcripts: tail only (`transcriptTailBytes`) or chunked (`compactionChunkBytes`), with an age cutoff (`DataSourceConfig`). Never `String(contentsOf:)` an unbounded user file in the polling path. Anything new that loops over user data needs a cap.
7. **Edit the user's config like a guest.** `~/.claude/settings.json`: read → refuse on invalid JSON (`.failed`, never overwrite) → dated backup (never overwrite a backup) → keep every unrelated key → atomic write. Cover each branch with a test in `StatusLineInstallerTests`.
8. **The chain command is the user's own command.** `chain-command` holds the status line command the *user* already had; it's executed by our script exactly as before. Never write anything else into it, never derive it from transcripts or JSON content.
9. **Log without leaking.** Use `os.Logger`; log error descriptions only (`privacy: .public` only for those). Never log transcript text, prompts, paths of user projects, session ids, tokens or limits values. No `print` of data.
10. **Public repo hygiene.** Never commit real home paths, emails, company domains, tokens, transcript samples or screenshots with real data (use `CCMONITOR_DEMO=1`). Bundle id stays `io.github.thiagotks2.ccmonitor`. Test fixtures use fake ids/paths (`/work/my-app`, `sess-1`). Before a commit, `git diff --cached | grep -nE '/Users/|@[a-z0-9-]+\.(com|br)|sk-[A-Za-z0-9]'` must be empty (docs that deliberately mention `~/` are fine).
11. **Debug hooks stay opt-in.** `CCMONITOR_DEBUG`/`CCMONITOR_DEMO` features (`DebugHooks`, `CCMONITOR_HOME`, demo backdrop) must remain inert unless the env var is set, and must not widen what a normal run can do.
12. **Packaging.** `scripts/package.sh` ad-hoc signs only; do not add entitlements (sandbox exceptions, network, Apple Events) or disable library validation without the user asking and a written reason in `docs/`.

## Review checklist (run mentally on every diff)

- Does any new code read a file/dir? → bounded, error-tolerant, path from `AppPaths`.
- Does any new code write a file? → location under `~/.ccmonitor` or the settings flow, permissions, atomic, tested.
- Does any string from data reach a path, a shell, a log or the UI as markup? → sanitized/escaped/not logged.
- Does anything run at launch that didn't before? → justified, documented.
- Is anything personal now in a tracked file? → remove.
- Is there a test for the hostile case (invalid JSON, huge/truncated file, symlink, missing dir, wrong type)?

## When something looks risky

Stop and tell the user: describe the risk and the least invasive fix. Do not silently weaken a rule above to make a feature work.
