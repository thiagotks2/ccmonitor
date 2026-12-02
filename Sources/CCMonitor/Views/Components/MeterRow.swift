import SwiftUI

/// Linha de medidor: título, valor e barra grossa estilo slider da Central de Controle.
struct MeterRow: View {
    let title: String
    let symbol: String
    let percent: Double?
    var subtitle: String = ""
    var detail: String = ""
    var tint: Color? = nil   // cor de temperatura (cache); nil = neutro
    var tag: String? = nil   // palavra de temperatura (quente/frio)
    var valueText: String? = nil  // substitui o "NN%" (ex.: tempo restante do cache)
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary).frame(width: 16)
                Text(title).font(.system(size: 13, weight: .semibold))
                if !subtitle.isEmpty { Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1) }
                Spacer()
                if let p = percent {
                    if let tag, let tint { Text(tag).font(.system(size: 11, weight: .medium)).foregroundStyle(tint) }
                    Text(valueText ?? "\(Int(p.rounded()))%").font(.system(size: 15, weight: .semibold).monospacedDigit())
                } else {
                    Text("—").foregroundStyle(.tertiary)
                }
            }
            HeatSlider(percent: percent ?? 0, tint: tint)
            if !detail.isEmpty { Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
        }
    }
}
