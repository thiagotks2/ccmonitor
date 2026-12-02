import SwiftUI

/// Botão flutuante de vidro (como "Editar Controles" da Central de Controle).
struct PillButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 18).padding(.vertical, 8)
                .glassTile(30).contentShape(Capsule())
        }.buttonStyle(.plain)
    }
}
