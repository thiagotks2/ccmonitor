import SwiftUI

/// Círculo branco com símbolo, como os ícones do Wi-Fi/Bluetooth.
struct IconBadge: View {
    let symbol: String
    var tint: Color = .blue
    var body: some View {
        Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(tint)
            .frame(width: 36, height: 36).background(.white, in: Circle())
    }
}
