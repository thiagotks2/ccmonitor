import Foundation
import notify
import Foundation

/// Ganchos de teste (só com CCMONITOR_DEBUG=1 ou modo demo), acionados por `notifyutil -p <nome>`:
/// `ccmonitor.toggle` abre/fecha o painel, `ccmonitor.flip` gira, `ccmonitor.click` clica em "x y" de `debug-click`.
@MainActor
final class DebugHooks {
    private var tokens: [Int32] = []

    struct Actions {
        var toggle: () -> Void
        var flip: () -> Void
        var click: (_ x: Double, _ y: Double) -> Void
    }

    init(paths: AppPaths, actions: Actions) {
        register("ccmonitor.toggle") { actions.toggle() }
        register("ccmonitor.flip") { actions.flip() }
        register("ccmonitor.click") {
            guard let (x, y) = Self.readPoint(at: paths.debugClickFile) else { return }
            actions.click(x, y)
        }
    }

    private func register(_ name: String, _ body: @escaping @MainActor () -> Void) {
        var token: Int32 = 0
        notify_register_dispatch(name, &token, .main) { _ in Task { @MainActor in body() } }
        tokens.append(token)
    }

    /// "x y" em pontos (separados por espaço).
    static func parsePoint(_ text: String) -> (Double, Double)? {
        let numbers = text.split(separator: " ").compactMap { Double($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        return numbers.count == 2 ? (numbers[0], numbers[1]) : nil
    }

    private static func readPoint(at url: URL) -> (Double, Double)? {
        (try? String(contentsOf: url, encoding: .utf8)).flatMap(parsePoint)
    }
}
