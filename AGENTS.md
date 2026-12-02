# CCMonitor

App nativo de barra de menu do macOS (SwiftUI `MenuBarExtra`) que mostra, para o Claude Code:
janela de contexto da sessão atual (frio → quente), limite de 5 horas e limite semanal.

## Comandos
- Build: `swift build -c release`
- Gerar o app: `scripts/package.sh` (gera `build/CCMonitor.app`; `--install` copia para `~/Applications`)
- Rodar em dev: `swift run CCMonitor`
- Testes: `scripts/test.sh` (Swift Testing; `swift test` puro falha com só as Command Line Tools — o script resolve)
- Capturar limites: configurar `scripts/statusline-capture.sh` como `statusLine` do Claude Code (ver `docs/statusline.md`)

## Estrutura
- `Sources/CCMonitor/` — código do app em camadas: `Model/`, `Data/`, `Presentation/`, `Support/`, `Views/`, `App/` + `Store.swift`
- `Tests/CCMonitorTests/` — testes (lógica sem AppKit/SwiftUI deve ficar em `Model/Data/Presentation/Support` para ser testável)
- `scripts/` — status line, `package.sh` (gera o .app), `make-icon.swift` (gera o ícone)
- `Resources/` — AppIcon.icns
- `docs/` — documentação do projeto
- `.agents/` — agents e skills genéricos. A skill `macos-patterns` não é versionada (sem arquivo de licença no repo de origem): `npx skills add fayazara/macos-app-skills`

## Regras
- Antes de escrever código: skills `engineering-standards` (arquitetura, SRP/SOLID, testes, definição de pronto) e `secure-coding` (segurança). São obrigatórias.
- Dependências externas (disco, processos, UserDefaults, login item) entram por protocolo e são injetadas (`App/AppComposition.swift` monta tudo); não use `FileManager.default`/`Date()`/singletons direto em lógica nova.
- Todo comportamento novo em `Model/Data/Presentation/Support` vem com teste.
- Textos via `L.t("pt", "en")` (Sources/CCMonitor/Support/L10n.swift): pt-BR e inglês automáticos pelo idioma do sistema.
- Swift/SwiftUI nativo, macOS 14+, sem dependências externas.
- Dados vêm de `~/.ccmonitor/sessions/*.json` (status line) e, como fallback, de `~/.claude/projects/*/*.jsonl`.
- Consultar `.agents/skills/macos-patterns/SKILL.md` antes de mexer em menu bar, activation policy, launch at login.
- Nunca criar commits sem o usuário pedir.

## Desenvolvimento
- `CCMONITOR_DEMO=1`: dados fictícios + fundo neutro (usado para gerar `docs/images/` via `scripts/make-screenshots.sh`). Nunca mexe nas configurações nem grava preferências.
- Hook (`.claude/settings.json`): `scripts/hooks/remind-maintenance.sh` lembra de atualizar o mapa/docs após editar `Sources/`, `scripts/` ou `Package.swift`.
- `CCMONITOR_DEBUG=1` (+ `CCMONITOR_HOME=<dir>` simula outra home para o instalador, ex.: Mac sem Claude Code): `notifyutil -p ccmonitor.toggle` abre/fecha o painel; `ccmonitor.flip` gira; `ccmonitor.click` clica em "x y" gravado em `~/.ccmonitor/debug-click`.
- Bundle ID: `io.github.thiagotks2.ccmonitor` (não usar domínios pessoais/corporativos em arquivos públicos).

## Manutenção (obrigatório ao mexer no código)
- Antes de buscar/ler código: leia a skill `ccmonitor-codebase-map` (`.agents/skills/`) — mapa de arquivos, fluxo de dados e armadilhas.
- Depois de qualquer mudança em código: siga `update-codebase-map` (atualiza o mapa; `scripts/codebase-symbols.sh` ajuda a conferir).
- Depois de qualquer recurso novo ou mudança visível: siga `update-docs-readme` (README em inglês, `docs/`, imagens via `scripts/make-screenshots.sh`).
- Depois de qualquer mudança em código do app: siga `deploy-local-app` (empacota, instala em `~/Applications`, para o app em execução e abre a versão nova).
