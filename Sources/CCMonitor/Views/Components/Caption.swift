import SwiftUI

func caption(_ text: String, symbol: String? = nil) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 5) {
        if let symbol { Image(systemName: symbol).font(.system(size: 10)).frame(width: 12) }
        Text(text).fixedSize(horizontal: false, vertical: true)
    }.font(.system(size: 11)).foregroundStyle(.secondary)
}
