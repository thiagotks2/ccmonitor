# Status line setup

CCMonitor configures this automatically on launch: it copies a small script to `~/.ccmonitor/statusline.sh` and sets `statusLine` in `~/.claude/settings.json` (a backup is kept at `settings.json.bak-ccmonitor-<date>`).

If you already have a `statusLine`, nothing is overwritten. The panel offers:

- **Combine** – your command is saved to `~/.ccmonitor/chain-command`. The script captures the JSON, then runs your command and prints its output, so your terminal line is unchanged.
- **Replace** – CCMonitor's line is used instead (backup kept).
- **Not now** – leave it as is.

The script writes each session's JSON to `~/.ccmonitor/sessions/<session_id>.json` (and the latest to `~/.ccmonitor/latest.json`). Without a chained command it prints `ctx NN% | Model` in the terminal.

The script source is `scripts/statusline-capture.sh`; `scripts/package.sh` embeds it in the app bundle.
