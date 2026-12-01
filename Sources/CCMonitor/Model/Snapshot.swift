import Foundation

struct Snapshot: Equatable {
    var sessions: [SessionInfo] = []
    var fiveHour: Limit?
    var weekly: Limit?
    /// Sessão em uso agora: a mais recente entre as que têm um Claude Code aberto. Sem processo aberto (ex.: após `exit`), nenhuma.
    var active: SessionInfo? { sessions.first { $0.live } }
    /// Outras sessões recentes, só as que não estão zeradas (contexto > 0), para o tile "Outras sessões".
    var others: [SessionInfo] {
        let a = active?.id
        return Array(sessions.filter { $0.id != a && $0.contextTokens > 0 }.prefix(Self.maxOthers))
    }
    static let maxOthers = 3
}
