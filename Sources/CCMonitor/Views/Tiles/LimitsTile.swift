import SwiftUI

/// Limites de uso (sem temperatura).
struct LimitsTile: View {
    let s: Snapshot
    let hint: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MeterRow(title: L.t("5 horas", "5 hours"), symbol: "clock", percent: s.fiveHour?.percent, detail: LimitText.detail(s.fiveHour, weekly: false))
            MeterRow(title: L.t("Semanal", "Weekly"), symbol: "calendar", percent: s.weekly?.percent, detail: LimitText.detail(s.weekly, weekly: true))
            if let hint { caption(hint) }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}
