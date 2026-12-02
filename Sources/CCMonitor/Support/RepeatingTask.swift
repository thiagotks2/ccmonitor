import Foundation

/// Executa uma ação a cada `interval` segundos na main thread até ser cancelada.
@MainActor
final class RepeatingTask {
    private var timer: Timer?

    init(interval: TimeInterval, action: @escaping @MainActor () async -> Void) {
        let t = Timer(timeInterval: interval, repeats: true) { _ in
            Task { @MainActor in await action() }
        }
        // `.common`: continua disparando mesmo durante rastreamento de eventos (cliques/menus), quando o modo padrão pausa.
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func cancel() { timer?.invalidate(); timer = nil }
    deinit { MainActor.assumeIsolated { timer?.invalidate() } }
}
