import SwiftUI

func heatColor(_ p: Double) -> Color {
    // frio (azul) -> morno (ciano/verde) -> quente (amarelo/laranja) -> em brasa (vermelho)
    let stops: [(Double, Double)] = [(0, 0.60), (40, 0.52), (65, 0.15), (85, 0.07), (100, 0.0)]
    let x = min(max(p, 0), 100)
    var hue = 0.0
    for k in 1..<stops.count where x <= stops[k].0 {
        let (p0, h0) = stops[k - 1], (p1, h1) = stops[k]
        hue = h0 + (h1 - h0) * (x - p0) / (p1 - p0)
        break
    }
    return Color(hue: hue, saturation: 0.78, brightness: 0.95)
}

func resetText(_ l: Limit?) -> String {
    guard let d = l?.resetsAt else { return "" }
    let s = Int(d.timeIntervalSinceNow)
    if s <= 0 { return L.t("Renovando…", "Renewing…") }
    let h = s / 3600, m = (s % 3600) / 60
    return h >= 24 ? "\(L.t("em", "in")) \(h / 24)d \(h % 24)h" : "\(L.t("em", "in")) \(h)h \(m)min"
}

func limitsHint(_ st: StatusLineInstaller.State) -> String {
    switch st {
    case .ready: return L.t("Aguardando dados de uma sessão do Claude Code.", "Waiting for data from a Claude Code session.")
    case .conflict: return L.t("Já existe outra status line no Claude Code.", "Claude Code already has another status line.")
    case .noClaudeCode: return L.t("Claude Code não encontrado neste Mac.", "Claude Code not found on this Mac.")
    case .unavailable: return L.t("Fora do .app: use scripts/package.sh.", "Running outside the .app: use scripts/package.sh.")
    case .failed(let e): return L.t("Falha ao configurar: ", "Setup failed: ") + e
    }
}

// MARK: - Estilo Central de Controle (vidro no macOS 26, material antes)

struct GlassTile: ViewModifier {
    var radius: CGFloat = 22
    @ViewBuilder func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if #available(macOS 26, *) {
            content.glassEffect(.regular, in: shape).shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        } else {
            content.background(.thinMaterial, in: shape)
                .overlay(shape.strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        }
    }
}
extension View { func glassTile(_ r: CGFloat = 22) -> some View { modifier(GlassTile(radius: r)) } }

/// Círculo branco com símbolo, como os ícones do Wi-Fi/Bluetooth.
struct IconBadge: View {
    let symbol: String
    var tint: Color = .blue
    var body: some View {
        Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(tint)
            .frame(width: 36, height: 36).background(.white, in: Circle())
    }
}

/// Barra grossa estilo slider da Central de Controle.
struct HeatSlider: View {
    let percent: Double
    var tint: Color? = nil  // nil = neutro (branco)
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.14))
                Capsule().fill(tint.map { AnyShapeStyle(LinearGradient(colors: [$0.opacity(0.55), $0], startPoint: .leading, endPoint: .trailing)) } ?? AnyShapeStyle(Color.white.opacity(0.9)))
                    .frame(width: max(14, g.size.width * min(percent, 100) / 100))
            }
        }.frame(height: 14)
    }
}

/// Linha de medidor: título, valor e barra grossa estilo slider da Central de Controle.
struct MeterRow: View {
    let title: String
    let symbol: String
    let percent: Double?
    var subtitle: String = ""
    var detail: String = ""
    var tint: Color? = nil   // cor de temperatura (cache); nil = neutro
    var tag: String? = nil   // palavra de temperatura (quente/frio)
    var valueText: String? = nil  // substitui o "NN%" (ex.: tempo restante do cache)
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary).frame(width: 16)
                Text(title).font(.system(size: 13, weight: .semibold))
                if !subtitle.isEmpty { Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1) }
                Spacer()
                if let p = percent {
                    if let tag, let tint { Text(tag).font(.system(size: 11, weight: .medium)).foregroundStyle(tint) }
                    Text(valueText ?? "\(Int(p.rounded()))%").font(.system(size: 15, weight: .semibold).monospacedDigit())
                } else {
                    Text("—").foregroundStyle(.tertiary)
                }
            }
            HeatSlider(percent: percent ?? 0, tint: tint)
            if !detail.isEmpty { Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

/// "Renova quarta-feira 14:00 · em 20h 32min" (semanal) / "Renova 20:12 · em 1h 52min" (5h; com o dia se não for hoje).
func limitDetail(_ l: Limit?, weekly: Bool) -> String {
    guard let d = l?.resetsAt else { return "" }
    let rel = resetText(l)
    if rel.hasSuffix("…") { return rel }
    let f = DateFormatter()
    f.locale = Locale.current
    f.setLocalizedDateFormatFromTemplate(weekly || !Calendar.current.isDateInToday(d) ? "EEEEjmm" : "jmm")
    return L.t("Renova ", "Resets ") + f.string(from: d) + " · " + rel
}

func compactionText(_ c: Compaction) -> String {
    if c.count == 0 { return L.t("Ainda não compactada", "Not compacted yet") }
    var t = L.t("Compactada \(c.count)×", "Compacted \(c.count)×")
    if let d = c.lastAt {
        let f = DateFormatter()
        f.locale = Locale.current
        f.setLocalizedDateFormatFromTemplate(Calendar.current.isDateInToday(d) ? "jmm" : "EEEjmm")
        t += L.t(" · última \(f.string(from: d))", " · last \(f.string(from: d))")
    }
    if let k = c.trigger { t += " (" + (k == "auto" ? L.t("automática", "auto") : L.t("manual", "manual")) + ")" }
    if let a = c.pre, let b = c.post { t += " · \(a / 1000)k → \(b / 1000)k" }
    return t
}

func caption(_ text: String, symbol: String? = nil) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 5) {
        if let symbol { Image(systemName: symbol).font(.system(size: 10)).frame(width: 12) }
        Text(text).fixedSize(horizontal: false, vertical: true)
    }.font(.system(size: 11)).foregroundStyle(.secondary)
}

/// Contexto: quanto da janela está ocupado (tamanho da conversa) + histórico de compactação.
struct ContextTile: View {
    let session: SessionInfo?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MeterRow(title: L.t("Contexto", "Context"), symbol: "text.alignleft", percent: session?.contextPercent,
                     subtitle: session?.project ?? L.t("Nenhuma sessão ativa", "No active session"),
                     detail: session.map { "\($0.model) · \($0.contextTokens / 1000)k \(L.t("de", "of")) \($0.contextWindow / 1000)k tokens" } ?? "")
            if let c = session?.compaction { caption(compactionText(c), symbol: "rectangle.compress.vertical") }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}

/// Sem Claude Code aberto: no lugar dos tiles de contexto e cache (que só fazem sentido para uma sessão viva).
struct NoSessionTile: View {
    var body: some View {
        HStack(spacing: 10) {
            IconBadge(symbol: "moon.zzz", tint: .gray)
            VStack(alignment: .leading, spacing: 2) {
                Text(L.t("Nenhuma sessão ativa", "No active session")).font(.system(size: 13, weight: .semibold))
                Text(L.t("Abra o Claude Code ou retome uma sessão (claude --resume) para ver o contexto e o cache.",
                         "Start Claude Code or resume a session (claude --resume) to see context and cache."))
                    .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}

/// Cache de prompt: temperatura por TEMPO (independente do tamanho do contexto).
struct CacheTile: View {
    let session: SessionInfo?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let c = session?.cache {
                MeterRow(title: L.t("Cache de prompt", "Prompt cache"), symbol: "flame", percent: c.fraction * 100,
                         tint: heatColor(c.heatPercent), tag: c.label, valueText: c.isWarm ? Dur.readable(c.remaining) : "—")
                caption(c.expiryLine, symbol: "clock")
                if let cost = c.costLine { caption(cost, symbol: "bolt") }
                if let st = c.statsLine { caption(st, symbol: "chart.bar") }
            } else {
                MeterRow(title: L.t("Cache de prompt", "Prompt cache"), symbol: "flame", percent: nil)
                caption(L.t("Sem dados de cache. Aparecem após uma mensagem na sessão, com a status line ativa.",
                            "No cache data yet. It appears after a message in the session, with the status line on."))
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}

/// Limites de uso (sem temperatura).
struct LimitsTile: View {
    let s: Snapshot
    let hint: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MeterRow(title: L.t("5 horas", "5 hours"), symbol: "clock", percent: s.fiveHour?.percent, detail: limitDetail(s.fiveHour, weekly: false))
            MeterRow(title: L.t("Semanal", "Weekly"), symbol: "calendar", percent: s.weekly?.percent, detail: limitDetail(s.weekly, weekly: true))
            if let hint { caption(hint) }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}

/// Outras sessões: ponto e texto na cor do cache de cada uma (cinza = sem dados de cache ainda).
struct SessionsTile: View {
    let sessions: [SessionInfo]
    var body: some View {
        let repeated = Set(Dictionary(grouping: sessions, by: \.project).filter { $0.value.count > 1 }.keys)
        VStack(alignment: .leading, spacing: 7) {
            Text(L.t("Outras sessões", "Other sessions")).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            ForEach(sessions) { x in
                let tint = x.cache.map { heatColor($0.heatPercent) }
                HStack(spacing: 6) {
                    Circle().fill(tint ?? Color.gray).frame(width: 7, height: 7)
                    Text(x.project).font(.system(size: 12)).lineLimit(1)
                    if repeated.contains(x.project) {  // mesmo projeto em várias sessões: diferencia pelo início do id
                        Text(String(x.id.prefix(4))).font(.system(size: 9, design: .monospaced)).foregroundStyle(.tertiary)
                    }
                    Spacer(minLength: 4)
                    if let c = x.cache {  // sem dados de cache: não mostra nada
                        Text(c.shortText).font(.system(size: 10)).foregroundStyle(tint ?? Color.secondary).lineLimit(1)
                    }
                    Text("\(Int(x.contextPercent))%").font(.system(size: 11).monospacedDigit()).foregroundStyle(.secondary)
                        .frame(width: 30, alignment: .trailing)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}

struct ConflictTile: View {
    let command: String
    @ObservedObject var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconBadge(symbol: "exclamationmark.triangle.fill", tint: .orange)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L.t("Status line já em uso", "Status line already in use")).font(.system(size: 13, weight: .semibold))
                    Text(command).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                }
            }
            Text(L.t("Para mostrar os limites de 5h e semanal, o CCMonitor precisa capturar os dados da status line.",
                     "To show the 5h and weekly limits, CCMonitor needs to capture the status line data."))
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Button(L.t("Combinar", "Combine")) { store.resolveStatusLine(.combine) }.buttonStyle(.borderedProminent)
                Button(L.t("Substituir", "Replace")) { store.resolveStatusLine(.replace) }.buttonStyle(.bordered)
                Button(L.t("Agora não", "Not now")) { store.dismissStatusLine() }.buttonStyle(.borderless)
            }.controlSize(.small)
            Text(L.t("Combinar mantém a sua e adiciona a captura. Substituir usa a do CCMonitor (backup em ~/.claude/settings.json.bak-ccmonitor-<date>).",
                     "Combine keeps yours and adds capture. Replace uses CCMonitor's (backup at ~/.claude/settings.json.bak-ccmonitor-<date>)."))
                .font(.system(size: 10)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}

/// Aviso quando o Claude Code não está instalado (não existe ~/.claude).
struct NoClaudeCodeTile: View {
    static let command = "curl -fsSL https://claude.ai/install.sh | bash"
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                IconBadge(symbol: "exclamationmark.triangle.fill", tint: .orange)
                Text(L.t("Claude Code não encontrado", "Claude Code not found")).font(.system(size: 13, weight: .semibold))
            }
            Text(L.t("O CCMonitor mostra dados do Claude Code. Para instalar, rode no Terminal:",
                     "CCMonitor shows data from Claude Code. To install it, run this in Terminal:"))
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Text(NoClaudeCodeTile.command).font(.system(size: 10, design: .monospaced)).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button(L.t("Copiar", "Copy")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(NoClaudeCodeTile.command, forType: .string)
                }.buttonStyle(.bordered).controlSize(.small)
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            Text(L.t("Depois, abra uma sessão (comando claude): a configuração é feita sozinha, sem reabrir o app.",
                     "Then start a session (the claude command): setup happens automatically, no need to reopen this app."))
                .font(.system(size: 10)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
            Link(L.t("Outras formas de instalar", "Other ways to install"), destination: URL(string: "https://claude.com/claude-code")!)
                .font(.system(size: 11))
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}

/// Botão flutuante de vidro (como "Editar Controles" da Central de Controle).
struct PillButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 18).padding(.vertical, 8)
                .glassTile(30).contentShape(Capsule())
        }.buttonStyle(.plain)
    }
}

struct ToggleRow: View {
    let title: String
    @Binding var isOn: Bool
    var body: some View {
        HStack {
            Text(title).font(.system(size: 13))
            Spacer()
            Toggle("", isOn: $isOn).toggleStyle(.switch).labelsHidden()
        }
    }
}

/// Gira entre frente e verso (eixo Y). O ângulo é animável, então funciona com withAnimation.
struct FlipContainer<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let front: Front
    let back: Back
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }
    var body: some View {
        // A frente dita o tamanho; o verso é sobreposto. A rotação só existe durante a animação:
        // parado, cada face fica sem transformação (hit-testing normal, nada intangível).
        front
            .rotation3DEffect(.degrees(angle < 90 ? angle : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.12)
            .opacity(angle < 90 ? 1 : 0).allowsHitTesting(angle < 90)
            .overlay {
                back
                    .rotation3DEffect(.degrees(angle >= 90 ? angle - 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.12)
                    .opacity(angle >= 90 ? 1 : 0).allowsHitTesting(angle >= 90)
            }
    }
}

struct PopoverView: View {
    @ObservedObject var store: Store

    var body: some View {
        FlipContainer(angle: store.flipped ? 180 : 0, front: frontFace, back: backFace)
            .padding(16).frame(width: 316)
    }

    private var frontFace: some View {
        let s = store.snapshot
        return VStack(spacing: 10) {
            if let a = s.active {
                ContextTile(session: a)
                CacheTile(session: a)
            } else {
                NoSessionTile()
            }
            LimitsTile(s: s, hint: (s.fiveHour == nil && s.weekly == nil && !store.statusLine.isConflict) ? limitsHint(store.statusLine) : nil)
            if case .conflict(let cmd) = store.statusLine, !store.statusLineDismissed {
                ConflictTile(command: cmd, store: store)
            }
            if case .noClaudeCode = store.statusLine { NoClaudeCodeTile() }
            if !s.others.isEmpty { SessionsTile(sessions: s.others) }
            PillButton(title: L.t("Ajustes", "Settings"), action: store.flip)
        }
    }

    private var backFace: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 10) {
                Text(L.t("Mostrar na barra de menu", "Show in menu bar")).font(.system(size: 13, weight: .semibold))
                ToggleRow(title: L.t("Contexto", "Context"), isOn: $store.menuBar.showContext)
                Divider()
                ToggleRow(title: L.t("5 horas", "5 hours"), isOn: $store.menuBar.showFiveHour)
                Divider()
                ToggleRow(title: L.t("Semanal", "Weekly"), isOn: $store.menuBar.showWeekly)
                Divider()
                ToggleRow(title: L.t("Cache (tempo restante)", "Cache (time left)"), isOn: $store.menuBar.showCache)
                Divider()
                ToggleRow(title: L.t("Cor do ícone pelo cache", "Icon color by cache"), isOn: $store.menuBar.showCacheTemp)
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()

            ToggleRow(title: L.t("Abrir ao iniciar", "Open at login"),
                      isOn: Binding(get: { store.launchAtLogin }, set: { store.setLaunchAtLogin($0) }))
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()

            Button { NSApplication.shared.terminate(nil) } label: {
                HStack(spacing: 10) {
                    IconBadge(symbol: "power", tint: Color(red: 0.88, green: 0.18, blue: 0.18))
                    Text(L.t("Sair do CCMonitor", "Quit CCMonitor")).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("⌘Q").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14).padding(.vertical, 10).glassTile(26).contentShape(Rectangle())
            }
            .buttonStyle(.plain).keyboardShortcut("q")

            PillButton(title: L.t("Concluído", "Done"), action: store.flip)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

extension Store {
    /// Gira o painel entre a frente e os Ajustes (com animação).
    func flip() { withAnimation(.easeInOut(duration: 0.55)) { flipped.toggle() } }
}
