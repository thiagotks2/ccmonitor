import SwiftUI

/// Barra grossa estilo slider da Central de Controle.
struct HeatSlider: View {
    let percent: Double
    var tint: Color? = nil  // nil = neutro (branco)
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.14))
                Capsule().fill(tint.map { AnyShapeStyle(LinearGradient(colors: [$0.opacity(0.55), $0], startPoint: .leading, endPoint: .trailing)) } ?? AnyShapeStyle(Color.white.opacity(0.9)))
                    .frame(width: max(14, g.size.width * min(percent, 100) / 100))
            }
        }.frame(height: 14)
    }
}
