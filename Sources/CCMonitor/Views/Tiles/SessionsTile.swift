import SwiftUI

/// Outras sessões: ponto e texto na cor do cache de cada uma (cinza = sem dados de cache ainda).
struct SessionsTile: View {
    let sessions: [SessionInfo]
    var body: some View {
        let repeated = Set(Dictionary(grouping: sessions, by: \.project).filter { $0.value.count > 1 }.keys)
        VStack(alignment: .leading, spacing: 7) {
            Text(L.t("Outras sessões", "Other sessions")).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            ForEach(sessions) { x in
                let tint = x.cache.map { heatColor($0.heatPercent) }
                HStack(spacing: 6) {
                    Circle().fill(tint ?? Color.gray).frame(width: 7, height: 7)
                    Text(x.project).font(.system(size: 12)).lineLimit(1)
                    if repeated.contains(x.project) {  // mesmo projeto em várias sessões: diferencia pelo início do id
                        Text(String(x.id.prefix(4))).font(.system(size: 9, design: .monospaced)).foregroundStyle(.tertiary)
                    }
                    Spacer(minLength: 4)
                    if let c = x.cache {  // sem dados de cache: não mostra nada
                        Text(c.shortText).font(.system(size: 10)).foregroundStyle(tint ?? Color.secondary).lineLimit(1)
                    }
                    Text("\(Int(x.contextPercent))%").font(.system(size: 11).monospacedDigit()).foregroundStyle(.secondary)
                        .frame(width: 30, alignment: .trailing)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}
