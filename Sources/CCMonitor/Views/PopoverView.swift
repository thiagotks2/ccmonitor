import SwiftUI

/// Conteúdo do painel: frente (tiles) e verso (Ajustes), que giram entre si.
struct PopoverView: View {
    @ObservedObject var store: Store

    var body: some View {
        FlipContainer(angle: store.flipped ? 180 : 0, front: frontFace, back: SettingsFace(store: store))
            .padding(16).frame(width: 316)
    }

    private var frontFace: some View {
        let snapshot = store.snapshot
        return VStack(spacing: 10) {
            if let active = snapshot.active {
                ContextTile(session: active)
                CacheTile(session: active)
            } else {
                NoSessionTile(onReload: { Task { await store.refresh() } })
            }
            LimitsTile(s: snapshot, hint: StatusLineHint.limitsHint(snapshot: snapshot, state: store.statusLine))
            if case .conflict(let command) = store.statusLine, !store.statusLineDismissed {
                ConflictTile(command: command, onResolve: store.resolveStatusLine, onDismiss: store.dismissStatusLine)
            }
            if case .noClaudeCode = store.statusLine { NoClaudeCodeTile() }
            if !snapshot.others.isEmpty { SessionsTile(sessions: snapshot.others) }
            PillButton(title: L.t("Ajustes", "Settings"), action: store.flip)
        }
    }
}

extension Store {
    /// Gira o painel entre a frente e os Ajustes (com animação).
    func flip() { withAnimation(.easeInOut(duration: 0.55)) { flipped.toggle() } }
}
