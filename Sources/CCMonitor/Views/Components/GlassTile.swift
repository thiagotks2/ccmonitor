import SwiftUI

/// Estilo Central de Controle: vidro no macOS 26, material antes.
struct GlassTile: ViewModifier {
    var radius: CGFloat = 22
    @ViewBuilder func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if #available(macOS 26, *) {
            content.glassEffect(.regular, in: shape).shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        } else {
            content.background(.thinMaterial, in: shape)
                .overlay(shape.strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        }
    }
}
extension View { func glassTile(_ r: CGFloat = 22) -> some View { modifier(GlassTile(radius: r)) } }
