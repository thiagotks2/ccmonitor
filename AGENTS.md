# CCMonitor

App nativo de barra de menu do macOS (SwiftUI `MenuBarExtra`) que mostra, para o Claude Code:
janela de contexto da sessão atual (frio → quente), limite de 5 horas e limite semanal.

## Comandos
- Build: `swift build -c release`
- Gerar o app: `scripts/package.sh` (gera `build/CCMonitor.app`; `--install` copia para `~/Applications`)
- Rodar em dev: `swift run CCMonitor`
- Capturar limites: configurar `scripts/statusline-capture.sh` como `statusLine` do Claude Code (ver `docs/statusline.md`)

## Estrutura
- `Sources/CCMonitor/` — código do app (main/AppDelegate, Views, Store, DataSource, Model)
- `scripts/` — status line, `package.sh` (gera o .app), `make-icon.swift` (gera o ícone)
- `Resources/` — AppIcon.icns
- `docs/` — documentação do projeto
- `.agents/` — agents e skills genéricos. A skill `macos-patterns` não é versionada (sem arquivo de licença no repo de origem): `npx skills add fayazara/macos-app-skills`

## Regras
- Textos via `L.t("pt", "en")` (Sources/CCMonitor/L10n.swift): pt-BR e inglês automáticos pelo idioma do sistema.
- Swift/SwiftUI nativo, macOS 14+, sem dependências externas.
- Dados vêm de `~/.ccmonitor/sessions/*.json` (status line) e, como fallback, de `~/.claude/projects/*/*.jsonl`.
- Consultar `.agents/skills/macos-patterns/SKILL.md` antes de mexer em menu bar, activation policy, launch at login.
- Nunca criar commits sem o usuário pedir.

## Desenvolvimento
- `CCMONITOR_DEMO=1`: dados fictícios + fundo neutro (usado para gerar `docs/images/`). Nunca mexe nas configurações do usuário.
- `CCMONITOR_DEBUG=1`: `notifyutil -p ccmonitor.toggle` abre/fecha o painel; `ccmonitor.flip` gira; `ccmonitor.click` clica em "x y" gravado em `~/.ccmonitor/debug-click`.
- Bundle ID: `io.github.thiagotks2.ccmonitor` (não usar domínios pessoais/corporativos em arquivos públicos).
