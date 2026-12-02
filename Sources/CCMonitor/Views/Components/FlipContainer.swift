import SwiftUI

/// Gira entre frente e verso (eixo Y). O ângulo é animável, então funciona com withAnimation.
struct FlipContainer<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let front: Front
    let back: Back
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }
    var body: some View {
        // A frente dita o tamanho; o verso é sobreposto. A rotação só existe durante a animação:
        // parado, cada face fica sem transformação (hit-testing normal, nada intangível).
        front
            .rotation3DEffect(.degrees(angle < 90 ? angle : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.12)
            .opacity(angle < 90 ? 1 : 0).allowsHitTesting(angle < 90)
            .overlay {
                back
                    .rotation3DEffect(.degrees(angle >= 90 ? angle - 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.12)
                    .opacity(angle >= 90 ? 1 : 0).allowsHitTesting(angle >= 90)
            }
    }
}
