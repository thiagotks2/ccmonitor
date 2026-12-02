import Foundation

/// Escala de temperatura: frio (azul) → morno (ciano/verde) → quente (amarelo/laranja) → em brasa (vermelho).
/// Pura (sem SwiftUI); `heatColor` a transforma em `Color`.
enum HeatScale {
    /// (posição 0...100, matiz 0...1)
    static let stops: [(position: Double, hue: Double)] = [(0, 0.60), (40, 0.52), (65, 0.15), (85, 0.07), (100, 0.0)]

    static func hue(_ percent: Double) -> Double {
        let x = min(max(percent, 0), 100)
        for k in 1..<stops.count where x <= stops[k].position {
            let (p0, h0) = stops[k - 1], (p1, h1) = stops[k]
            return h0 + (h1 - h0) * (x - p0) / (p1 - p0)
        }
        return 0
    }
}
