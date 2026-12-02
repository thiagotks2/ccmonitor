import SwiftUI

/// Cor da escala de temperatura (frio → em brasa) para uma posição 0...100.
func heatColor(_ p: Double) -> Color { Color(hue: HeatScale.hue(p), saturation: 0.78, brightness: 0.95) }
