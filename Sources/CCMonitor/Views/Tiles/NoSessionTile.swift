import SwiftUI

/// Sem Claude Code aberto: no lugar dos tiles de contexto e cache (que só fazem sentido para uma sessão viva).
struct NoSessionTile: View {
    var onReload: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            IconBadge(symbol: "moon.zzz.fill", tint: Color(red: 0.25, green: 0.28, blue: 0.38))
            VStack(alignment: .leading, spacing: 2) {
                Text(L.t("Nenhuma sessão ativa", "No active session")).font(.system(size: 13, weight: .semibold))
                Text(L.t("Abra o Claude Code ou retome uma sessão (claude --resume) para ver o contexto e o cache.",
                         "Start Claude Code or resume a session (claude --resume) to see context and cache."))
                    .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(action: onReload) {
                Image(systemName: "arrow.clockwise").font(.system(size: 13, weight: .semibold))
                    .frame(width: 28, height: 28).contentShape(Circle())
            }
            .buttonStyle(.plain).help(L.t("Recarregar", "Reload"))
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}
