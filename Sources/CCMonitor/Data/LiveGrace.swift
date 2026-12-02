import Foundation

/// Estabiliza a detecção de sessões abertas: um scan de processos pode falhar por instantes (processo reiniciando,
/// `sysctl`/`proc_pidinfo` com erro transitório). Uma sessão que estava viva continua viva por `grace` segundos
/// depois do último scan que a viu, para o painel não piscar "Nenhuma sessão ativa".
final class LiveGrace: @unchecked Sendable {
    private let grace: TimeInterval
    private let now: () -> Date
    private let lock = NSLock()
    private var lastSeen: [String: Date] = [:]   // id da sessão → último instante em que estava viva

    init(grace: TimeInterval, now: @escaping () -> Date) {
        self.grace = grace
        self.now = now
    }

    func apply(_ input: [SessionInfo]) -> [SessionInfo] {
        lock.lock(); defer { lock.unlock() }
        let t = now()
        var sessions = input
        for i in sessions.indices {
            let id = sessions[i].id
            if sessions[i].live {
                lastSeen[id] = t
            } else if let seen = lastSeen[id], t.timeIntervalSince(seen) < grace {
                sessions[i].live = true
            }
        }
        let ids = Set(sessions.map(\.id))
        lastSeen = lastSeen.filter { ids.contains($0.key) && t.timeIntervalSince($0.value) < grace }
        return sessions
    }
}
