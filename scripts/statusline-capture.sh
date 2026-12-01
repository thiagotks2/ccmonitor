#!/bin/bash
# Status line do Claude Code: grava o JSON recebido para o CCMonitor ler.
# Se existir ~/.ccmonitor/chain-command (status line original do usuário), executa-o
# e mostra a saída dele; senão imprime uma linha curta padrão.
DIR="$HOME/.ccmonitor"
mkdir -p "$DIR/sessions"
INPUT=$(cat)
SID=$(printf '%s' "$INPUT" | /usr/bin/python3 -c 'import sys,json;print(json.load(sys.stdin).get("session_id","unknown"))' 2>/dev/null)
printf '%s' "$INPUT" > "$DIR/sessions/${SID:-unknown}.json.tmp" && mv "$DIR/sessions/${SID:-unknown}.json.tmp" "$DIR/sessions/${SID:-unknown}.json"
printf '%s' "$INPUT" > "$DIR/latest.json"
if [ -s "$DIR/chain-command" ]; then
  printf '%s' "$INPUT" | /bin/sh -c "$(cat "$DIR/chain-command")"
else
  printf '%s' "$INPUT" | /usr/bin/python3 -c '
import sys,json
d=json.load(sys.stdin)
p=(d.get("context_window") or {}).get("used_percentage")
m=(d.get("model") or {}).get("display_name","")
print(f"ctx {round(p)}% | {m}" if p is not None else m)
' 2>/dev/null
fi
