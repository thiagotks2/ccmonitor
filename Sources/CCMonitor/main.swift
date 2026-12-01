import AppKit

// Entrada AppKit pura (sem cena SwiftUI): evita janelas vazias ao reabrir o app.
MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
