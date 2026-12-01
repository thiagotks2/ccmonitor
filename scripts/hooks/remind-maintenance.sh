#!/bin/bash
# Hook PostToolUse (Edit|Write|MultiEdit): ao editar código do projeto, lembra de manter
# o mapa da codebase e a documentação em dia. Não bloqueia nada; só injeta contexto.
input=$(cat)
file=$(printf '%s' "$input" | /usr/bin/python3 -c 'import sys,json;print((json.load(sys.stdin).get("tool_input") or {}).get("file_path",""))' 2>/dev/null)
case "$file" in
  */Sources/*|*/scripts/*|*/Package.swift) ;;
  *) exit 0 ;;
esac
msg="CCMonitor maintenance: you edited project code. Before reporting the work as done, follow the skill update-codebase-map (keep .agents/skills/ccmonitor-codebase-map accurate) and, if the change is user-visible, the skill update-docs-readme (README, docs, screenshots) — unless the user said to hold the docs."
/usr/bin/python3 -c 'import json,sys;print(json.dumps({"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":sys.argv[1]}}))' "$msg"
