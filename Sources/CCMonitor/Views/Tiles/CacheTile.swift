import SwiftUI

/// Cache de prompt: temperatura por TEMPO (independente do tamanho do contexto).
struct CacheTile: View {
    let session: SessionInfo?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let c = session?.cache {
                MeterRow(title: L.t("Cache de prompt", "Prompt cache"), symbol: "flame", percent: c.fraction * 100,
                         tint: heatColor(c.heatPercent), tag: c.label, valueText: c.isWarm ? Dur.readable(c.remaining) : "—")
                caption(c.expiryLine, symbol: "clock")
                if let cost = c.costLine { caption(cost, symbol: "bolt") }
                if let st = c.statsLine { caption(st, symbol: "chart.bar") }
            } else {
                MeterRow(title: L.t("Cache de prompt", "Prompt cache"), symbol: "flame", percent: nil)
                caption(L.t("Sem dados de cache. Aparecem após uma mensagem na sessão, com a status line ativa.",
                            "No cache data yet. It appears after a message in the session, with the status line on."))
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}
