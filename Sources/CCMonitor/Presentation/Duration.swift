import Foundation

enum Dur {
    /// Duração compacta para a barra de menu: "3d3h", "2h09", "47m".
    static func compact(_ s: TimeInterval) -> String {
        let m = max(0, Int(s) / 60)
        if m >= 1440 { return "\(m / 1440)d\((m % 1440) / 60)h" }
        if m >= 60 { return "\(m / 60)h" + String(format: "%02d", m % 60) }
        return "\(m)m"
    }

    /// Duração legível para os tiles: "<1min", "47min", "2h", "1h 5min".
    static func readable(_ s: TimeInterval) -> String {
        let m = Int(s) / 60
        if m < 1 { return "<1min" }
        return m >= 60 ? (m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)min") : "\(m)min"
    }
}
