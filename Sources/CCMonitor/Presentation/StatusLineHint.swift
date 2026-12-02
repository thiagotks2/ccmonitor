import Foundation

enum StatusLineHint {
    /// Explica por que os limites não aparecem, ou `nil` se há dados (ou se o aviso de conflito já fala por si).
    static func limitsHint(snapshot: Snapshot, state: StatusLineInstaller.State) -> String? {
        guard snapshot.fiveHour == nil, snapshot.weekly == nil, !state.isConflict else { return nil }
        return text(state)
    }

    static func text(_ state: StatusLineInstaller.State) -> String {
        switch state {
        case .ready: return L.t("Aguardando dados de uma sessão do Claude Code.", "Waiting for data from a Claude Code session.")
        case .conflict: return L.t("Já existe outra status line no Claude Code.", "Claude Code already has another status line.")
        case .noClaudeCode: return L.t("Claude Code não encontrado neste Mac.", "Claude Code not found on this Mac.")
        case .unavailable: return L.t("Fora do .app: use scripts/package.sh.", "Running outside the .app: use scripts/package.sh.")
        case .failed(let e): return L.t("Falha ao configurar: ", "Setup failed: ") + e
        }
    }
}
