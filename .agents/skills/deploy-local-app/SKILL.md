---
name: deploy-local-app
description: After ANY code change in this repo (Sources/, Resources/, scripts/package.sh, Package.swift), rebuild the .app, install it in ~/Applications, stop the running CCMonitor and launch the updated one, in the same turn, before reporting the work as done.
---

# Install and relaunch the updated app

The user runs CCMonitor from `~/Applications`. After every code change, once tests pass, the running copy must be replaced:

1. `scripts/package.sh --install` (builds release, generates `build/CCMonitor.app`, copies to `~/Applications`).
2. Stop the running app: `pkill -x CCMonitor` (ignore "no process"); wait until `pgrep -x CCMonitor` is empty.
3. Launch the new one: `open ~/Applications/CCMonitor.app`.
4. Confirm with `pgrep -x CCMonitor` that it is running; report if it is not.
5. Mention in the final answer that the app was reinstalled and relaunched (one line).

Skip only for changes that do not affect the app (docs, tests only, skills).
