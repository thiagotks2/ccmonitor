#!/bin/bash
# Lista arquivos, linhas e declarações de alto nível — para conferir/atualizar o mapa da codebase
# (.agents/skills/ccmonitor-codebase-map/SKILL.md) gastando poucos tokens.
cd "$(dirname "$0")/.."
for f in $(find Sources Tests -name "*.swift" | sort) scripts/*; do
  [ -f "$f" ] || continue
  printf '\n## %s (%s lines)\n' "$f" "$(wc -l < "$f" | tr -d ' ')"
  case "$f" in
    *.swift) grep -nE '^(@main|final class|class|struct|enum|extension|func)|^    (static )?(private )?func |^    @Published' "$f" | sed 's/ *{$//' | cut -c1-120 ;;
    *) head -3 "$f" | sed -n '2,3p' ;;
  esac
done
