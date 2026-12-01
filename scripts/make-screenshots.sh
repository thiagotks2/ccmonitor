#!/bin/bash
# Regenera docs/images/panel.png e settings.png com o modo demo (dados fictícios, UI em inglês).
# Uso: scripts/make-screenshots.sh   (usa build/CCMonitor.app; gera se não existir)
# Atenção: encerra o CCMonitor em execução e o reabre ao final (de ~/Applications) se estava aberto.
set -e
cd "$(dirname "$0")/.."
APP="${APP:-build/CCMonitor.app}"
[ -d "$APP" ] || scripts/package.sh
WAS_RUNNING=$(pgrep -x CCMonitor || true)
pkill -x CCMonitor || true; sleep 1
rm -f ~/.ccmonitor/demo-frame.txt
open -n --env CCMONITOR_DEMO=1 "$APP" --args -AppleLanguages '(en)' -AppleLocale en_US
sleep 4
notifyutil -p ccmonitor.toggle; sleep 1.2
read -r X Y W H <<< "$(cat ~/.ccmonitor/demo-frame.txt)"
screencapture -x -R"$X,$Y,$W,$H" docs/images/panel.png
notifyutil -p ccmonitor.flip; sleep 1.3
screencapture -x -R"$X,$Y,$W,480" docs/images/settings.png
pkill -x CCMonitor || true
rm -f ~/.ccmonitor/demo-frame.txt
[ -n "$WAS_RUNNING" ] && open ~/Applications/CCMonitor.app || true
echo "OK docs/images/panel.png docs/images/settings.png"
