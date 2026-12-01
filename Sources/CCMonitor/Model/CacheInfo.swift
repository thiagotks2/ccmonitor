import Foundation

/// Cache de prompt da sessão (vem de `prompt_cache` na status line). Quente = dentro do TTL; frio = expirou.
/// Não confundir com o contexto: o cache é do servidor, depende de TEMPO; o contexto é o tamanho da conversa.
/// Dados puros; os textos de exibição estão em `Presentation/CacheInfo+Text.swift`.
struct CacheInfo: Equatable {
    var expiresAt: Date
    var ttl: TimeInterval
    var recacheTokens: Int?
    var hitRatio: Double?
    var misses: Int = 0
    var lastMissCause: String?
    var requests: Int?

    func remaining(at now: Date = Date()) -> TimeInterval { expiresAt.timeIntervalSince(now) }
    func isWarm(at now: Date = Date()) -> Bool { remaining(at: now) > 0 }
    /// 1 = acabou de ser aquecido, 0 = frio.
    func fraction(at now: Date = Date()) -> Double { isWarm(at: now) ? min(1, remaining(at: now) / max(ttl, 1)) : 0 }
    /// Posição na escala de cores (0 azul … 85 laranja): esfria conforme o tempo passa.
    func heatPercent(at now: Date = Date()) -> Double { fraction(at: now) * Self.maxHeat }

    var remaining: TimeInterval { remaining() }
    var isWarm: Bool { isWarm() }
    var fraction: Double { fraction() }
    var heatPercent: Double { heatPercent() }

    /// Topo da escala de calor usada pelo cache (o resto, 85–100, fica para "em brasa").
    static let maxHeat = 85.0
    /// Abaixo desta fração do TTL o cache é considerado "esfriando".
    static let coolingFraction = 0.2

    /// "1h" → 3600, "5m" → 300, "30s" → 30. Sem unidade conhecida, minutos.
    static func parseTTL(_ text: String) -> TimeInterval {
        let n = Double(text.dropLast()) ?? 5
        if text.hasSuffix("h") { return n * 3600 }
        if text.hasSuffix("s") { return n }
        return n * 60
    }
}
