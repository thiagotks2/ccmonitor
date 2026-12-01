import Foundation

/// Marca como `live` as sessões que têm um Claude Code aberto: cada processo `claude` cobre uma sessão do mesmo
/// diretório (a mais recente); se foi iniciado com `--resume <id>`, cobre exatamente essa. Sem processo → nenhuma.
/// Espera as sessões ordenadas da mais recente para a mais antiga.
struct LiveSessionMarker {
    var scanner: ProcessScanning

    func mark(_ input: [SessionInfo]) -> [SessionInfo] {
        var sessions = input
        var quota: [String: Int] = [:]   // diretório → nº de processos abertos nele
        var resumed: [String] = []
        for p in scanner.scan() {
            quota[FS.normalized(p.cwd), default: 0] += 1
            if let id = p.sessionId { resumed.append(id) }
        }
        guard !quota.isEmpty else { return sessions }
        for id in resumed {
            guard let i = sessions.firstIndex(where: { $0.id == id }), !sessions[i].live else { continue }
            sessions[i].live = true
            consume(&quota, for: sessions[i])
        }
        for i in sessions.indices where !sessions[i].live && !sessions[i].cwd.isEmpty {
            if consume(&quota, for: sessions[i]) { sessions[i].live = true }
        }
        return sessions
    }

    /// Gasta uma vaga do diretório da sessão; `false` se não havia.
    @discardableResult
    private func consume(_ quota: inout [String: Int], for session: SessionInfo) -> Bool {
        let key = FS.normalized(session.cwd)
        guard let q = quota[key], q > 0 else { return false }
        quota[key] = q - 1
        return true
    }
}
