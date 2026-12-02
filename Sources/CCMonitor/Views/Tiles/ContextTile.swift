import SwiftUI

/// Contexto: quanto da janela está ocupado (tamanho da conversa) + histórico de compactação.
struct ContextTile: View {
    let session: SessionInfo?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MeterRow(title: L.t("Contexto", "Context"), symbol: "text.alignleft", percent: session?.contextPercent,
                     subtitle: session?.project ?? L.t("Nenhuma sessão ativa", "No active session"),
                     detail: session.map { "\($0.model) · \($0.contextTokens / 1000)k \(L.t("de", "of")) \($0.contextWindow / 1000)k tokens" } ?? "")
            if let c = session?.compaction { caption(CompactionText.text(c), symbol: "rectangle.compress.vertical") }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}
