import Foundation

enum Model {
    /// "claude-sonnet-5-5" -> "Sonnet 5.5"
    static func pretty(_ id: String) -> String {
        guard id.hasPrefix("claude-") else { return id }
        let parts = id.dropFirst(7).split(separator: "-").map(String.init)
        guard let name = parts.first else { return id }
        let ver = parts.dropFirst().filter { Int($0) != nil && $0.count < 3 }.joined(separator: ".")
        return name.capitalized + (ver.isEmpty ? "" : " " + ver)
    }
}
