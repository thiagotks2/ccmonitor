import Foundation

/// Contrato (observado, não documentado) do JSON que o Claude Code entrega à status line.
/// Cada campo é tolerante: tipo inesperado ou ausência viram `nil`, nunca derrubam a leitura inteira.
struct StatusLinePayload: Decodable {
    var sessionId: String?
    var cwd: String?
    var workspace: Workspace?
    var model: ModelInfo?
    var contextWindow: ContextWindow?
    var rateLimits: RateLimits?
    var promptCache: PromptCache?

    struct Workspace: Decodable { var currentDir: String?
        enum CodingKeys: String, CodingKey { case currentDir = "current_dir" } }
    struct ModelInfo: Decodable { var displayName: String?
        enum CodingKeys: String, CodingKey { case displayName = "display_name" } }
    struct ContextWindow: Decodable { var usedPercentage: Double?; var contextWindowSize: Int?
        enum CodingKeys: String, CodingKey { case usedPercentage = "used_percentage", contextWindowSize = "context_window_size" } }
    struct RateLimits: Decodable { var fiveHour: RateLimit?; var sevenDay: RateLimit?
        enum CodingKeys: String, CodingKey { case fiveHour = "five_hour", sevenDay = "seven_day" } }
    struct RateLimit: Decodable { var usedPercentage: Double?; var resetsAt: EpochDate?
        enum CodingKeys: String, CodingKey { case usedPercentage = "used_percentage", resetsAt = "resets_at" } }
    struct PromptCache: Decodable {
        var expiresAt: EpochDate?
        var ttl: String?
        var hitRatio: Double?
        var misses: Int?
        var lastMissCause: String?
        var requests: Int?
        var recacheTokensIfCold: Int?
        enum CodingKeys: String, CodingKey {
            case expiresAt = "expires_at", ttl, hitRatio = "hit_ratio", misses
            case lastMissCause = "last_miss_cause", requests, recacheTokensIfCold = "recache_tokens_if_cold"
        }

        /// Cada campo é tolerante: um tipo inesperado em um deles não pode descartar o cache inteiro.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            expiresAt = c.lenient(.expiresAt)
            ttl = c.lenient(.ttl)
            hitRatio = c.lenient(.hitRatio)
            misses = c.lenient(.misses)
            requests = c.lenient(.requests)
            recacheTokensIfCold = c.lenient(.recacheTokensIfCold)
            lastMissCause = (try? c.decodeIfPresent(MissCause.self, forKey: .lastMissCause))??.text
        }
    }

    /// `last_miss_cause`: texto (formato antigo) ou `{"causes": ["..."]}` (atual).
    struct MissCause: Decodable {
        var text: String?
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let s = try? c.decode(String.self) { text = s; return }
            struct Wrapper: Decodable { var causes: [String]? }
            let joined = (try? c.decode(Wrapper.self))?.causes?.joined(separator: ", ")
            text = (joined?.isEmpty ?? true) ? nil : joined
        }
    }

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id", cwd, workspace, model, contextWindow = "context_window"
        case rateLimits = "rate_limits", promptCache = "prompt_cache"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sessionId = c.lenient(.sessionId)
        cwd = c.lenient(.cwd)
        workspace = c.lenient(.workspace)
        model = c.lenient(.model)
        contextWindow = c.lenient(.contextWindow)
        rateLimits = c.lenient(.rateLimits)
        promptCache = c.lenient(.promptCache)
    }

    /// Diretório do projeto: `workspace.current_dir`, senão `cwd`.
    var projectDir: String { workspace?.currentDir ?? cwd ?? "" }
}

/// Instante em segundos ou milissegundos desde 1970, ou texto ISO-8601.
struct EpochDate: Decodable, Equatable {
    var date: Date
    /// Acima disto o número está em milissegundos.
    static let millisecondThreshold = 1e12

    init(date: Date) { self.date = date }
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let n = try? c.decode(Double.self) {
            date = Self.fromEpoch(n)
        } else if let s = try? c.decode(String.self), let d = ISODate.parse(s) {
            date = d
        } else {
            throw DecodingError.dataCorruptedError(in: c, debugDescription: "not an epoch or ISO date")
        }
    }
    static func fromEpoch(_ v: Double) -> Date {
        Date(timeIntervalSince1970: v > millisecondThreshold ? v / 1000 : v)
    }
}

extension KeyedDecodingContainer {
    /// Decodifica o campo ou devolve `nil` se faltar ou tiver tipo inesperado.
    func lenient<T: Decodable>(_ key: Key) -> T? { try? decodeIfPresent(T.self, forKey: key) }
}

// MARK: - Payload → modelo de domínio

extension Limit {
    init?(_ p: StatusLinePayload.RateLimit?) {
        guard let p, let percent = p.usedPercentage else { return nil }
        self.init(percent: percent, resetsAt: p.resetsAt?.date)
    }
}

extension CacheInfo {
    init?(_ p: StatusLinePayload.PromptCache?) {
        guard let p, let expires = p.expiresAt else { return nil }
        self.init(expiresAt: expires.date, ttl: CacheInfo.parseTTL(p.ttl ?? "5m"),
                  recacheTokens: p.recacheTokensIfCold, hitRatio: p.hitRatio, misses: p.misses ?? 0,
                  lastMissCause: p.lastMissCause, requests: p.requests)
    }
}
