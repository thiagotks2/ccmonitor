import Foundation

struct Limit: Equatable {
    var percent: Double          // 0...100
    var resetsAt: Date?
}

/// Cache de prompt da sessão (vem de `prompt_cache` na status line). Quente = dentro do TTL; frio = expirou.
/// Não confundir com o contexto: o cache é do servidor, depende de TEMPO; o contexto é o tamanho da conversa.
struct CacheInfo: Equatable {
    var expiresAt: Date
    var ttl: TimeInterval
    var recacheTokens: Int?
    var hitRatio: Double?
    var misses: Int = 0
    var lastMissCause: String?
    var requests: Int?

    var remaining: TimeInterval { expiresAt.timeIntervalSinceNow }
    var isWarm: Bool { remaining > 0 }
    /// 1 = acabou de ser aquecido, 0 = frio.
    var fraction: Double { isWarm ? min(1, remaining / max(ttl, 1)) : 0 }
    /// Posição na escala de cores (0 azul … 85 laranja): esfria conforme o tempo passa.
    var heatPercent: Double { fraction * 85 }
    var label: String {
        if !isWarm { return L.t("frio", "cold") }
        return fraction <= 0.2 ? L.t("esfriando", "cooling") : L.t("quente", "warm")
    }
    var ttlText: String { Self.duration(ttl) }
    /// Texto curto para listas: "quente · 47min" / "frio há 15min".
    var shortText: String {
        isWarm ? "\(label) · \(Self.duration(remaining))" : L.t("frio há \(Self.duration(-remaining))", "cold \(Self.duration(-remaining)) ago")
    }

    private var clock: String {
        let f = DateFormatter()
        f.locale = Locale.current
        f.setLocalizedDateFormatFromTemplate(Calendar.current.isDateInToday(expiresAt) ? "jmm" : "EEEjmm")
        return f.string(from: expiresAt)
    }
    var expiryLine: String {
        isWarm ? L.t("Esfria às \(clock) · em \(Self.duration(remaining))", "Cools at \(clock) · in \(Self.duration(remaining))")
               : L.t("Esfriou às \(clock) · há \(Self.duration(-remaining))", "Went cold at \(clock) · \(Self.duration(-remaining)) ago")
    }
    var costLine: String? {
        recacheTokens.map { L.t("Se esfriar, a próxima mensagem reprocessa ~\($0 / 1000)k tokens.", "If cold, the next message reprocesses ~\($0 / 1000)k tokens.") }
    }
    var statsLine: String? {
        var parts: [String] = []
        if let h = hitRatio { parts.append(L.t("Aproveitamento \(Int((h * 100).rounded()))%", "Hit rate \(Int((h * 100).rounded()))%")) }
        if misses > 0 {
            parts.append(L.t("\(misses) perda(s)", "\(misses) miss(es)") + (lastMissCause.map { " · " + $0 } ?? ""))
        } else if requests != nil {
            parts.append(L.t("nenhuma perda", "no misses"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
    static func duration(_ s: TimeInterval) -> String {
        let m = Int(s) / 60
        if m < 1 { return "<1min" }
        return m >= 60 ? (m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)min") : "\(m)min"
    }
}

/// Histórico de compactações da conversa (lido dos registros `compact_boundary` do transcript).
struct Compaction: Equatable {
    var count = 0
    var lastAt: Date?
    var trigger: String?
    var pre: Int?
    var post: Int?
}

struct SessionInfo: Identifiable, Equatable {
    var id: String
    var project: String
    var model: String
    var contextTokens: Int
    var contextWindow: Int
    var updated: Date
    var cache: CacheInfo? = nil
    var compaction: Compaction? = nil
    var cwd: String = ""      // diretório do projeto (para casar com o processo `claude`)
    var live = false          // há um processo do Claude Code aberto nessa sessão agora
    var contextPercent: Double { min(100, Double(contextTokens) / Double(max(contextWindow, 1)) * 100) }
}

struct Snapshot: Equatable {
    var sessions: [SessionInfo] = []
    var fiveHour: Limit?
    var weekly: Limit?
    /// Sessão em uso agora: a mais recente entre as que têm um Claude Code aberto. Sem processo aberto (ex.: após `exit`), nenhuma.
    var active: SessionInfo? { sessions.first { $0.live } }
    /// Outras sessões recentes, só as que não estão zeradas (contexto > 0), para o tile "Outras sessões".
    var others: [SessionInfo] {
        let a = active?.id
        return Array(sessions.filter { $0.id != a && $0.contextTokens > 0 }.prefix(3))
    }
}

enum Dur {
    /// Duração compacta para a barra de menu: "3d3h", "2h09", "47m".
    static func compact(_ s: TimeInterval) -> String {
        let m = max(0, Int(s) / 60)
        if m >= 1440 { return "\(m / 1440)d\((m % 1440) / 60)h" }
        if m >= 60 { return "\(m / 60)h" + String(format: "%02d", m % 60) }
        return "\(m)m"
    }
}

enum Heat {
    /// frio -> quente
    static func label(_ p: Double) -> String {
        switch p {
        case ..<40: return L.t("frio", "cool")
        case ..<65: return L.t("morno", "warm")
        case ..<85: return L.t("quente", "hot")
        default: return L.t("em brasa", "blazing")
        }
    }
}

enum Model {
    /// "claude-sonnet-5-5" -> "Sonnet 5.5"
    static func pretty(_ id: String) -> String {
        guard id.hasPrefix("claude-") else { return id }
        let parts = id.dropFirst(7).split(separator: "-").map(String.init)
        guard let name = parts.first else { return id }
        let ver = parts.dropFirst().filter { Int($0) != nil && $0.count < 3 }.joined(separator: ".")
        return name.capitalized + (ver.isEmpty ? "" : " " + ver)
    }
}

extension Snapshot {
    /// Dados fictícios (CCMONITOR_DEMO=1) para gerar as imagens do README sem expor dados reais.
    static func demo() -> Snapshot {
        let now = Date()
        func s(_ name: String, _ model: String, _ tokens: Int, cache: CacheInfo?, compaction: Compaction? = nil) -> SessionInfo {
            SessionInfo(id: name, project: name, model: model, contextTokens: tokens, contextWindow: 1_000_000,
                        updated: now, cache: cache, compaction: compaction, live: name == "my-app")
        }
        func cache(_ remaining: TimeInterval) -> CacheInfo {
            CacheInfo(expiresAt: now.addingTimeInterval(remaining), ttl: 3600, recacheTokens: 240_000,
                      hitRatio: 0.98, misses: 0, lastMissCause: nil, requests: 62)
        }
        var snap = Snapshot()
        snap.sessions = [
            s("my-app", "Sonnet 5.5", 240_000, cache: cache(48 * 60),
              compaction: Compaction(count: 2, lastAt: now.addingTimeInterval(-7200), trigger: "auto", pre: 368_000, post: 46_000)),
            s("api-server", "Opus 5.5", 180_000, cache: cache(20 * 60)),
            s("landing-page", "Sonnet 5.5", 610_000, cache: cache(-15 * 60)),
            s("docs-site", "Haiku 5.5", 90_000, cache: cache(55 * 60)),
        ]
        snap.fiveHour = Limit(percent: 38, resetsAt: now.addingTimeInterval(2 * 3600 + 10 * 60))
        snap.weekly = Limit(percent: 52, resetsAt: now.addingTimeInterval(3 * 86400 + 4 * 3600))
        return snap
    }
}
