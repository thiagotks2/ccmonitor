import Foundation

/// Executa uma ação a cada `interval` segundos na main thread até ser cancelada.
@MainActor
final class RepeatingTask {
    private var timer: Timer?

    init(interval: TimeInterval, action: @escaping @MainActor () async -> Void) {
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            Task { @MainActor in await action() }
        }
    }

    func cancel() { timer?.invalidate(); timer = nil }
    deinit { MainActor.assumeIsolated { timer?.invalidate() } }
}
