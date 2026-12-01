import Foundation

/// Raiz de composição: escolhe as implementações reais ou de demonstração e monta o `Store`.
@MainActor
enum AppComposition {
    static let pollInterval: TimeInterval = 3

    struct Services {
        let store: Store
        /// `nil` no modo demo (dados fixos, sem polling).
        let poller: RepeatingTask?
    }

    static func makeServices(_ env: AppEnvironment) -> Services {
        if env.isDemo {
            let store = Store(provider: DemoSnapshotProvider(), installer: StatusLineInstaller(paths: env.paths),
                              preferences: InMemoryPreferences(), loginItem: SMLoginItem(),
                              snapshot: .demo(), statusLine: .ready)
            return Services(store: store, poller: nil)
        }
        let installer = StatusLineInstaller(paths: env.paths)
        let store = Store(provider: DataSource(paths: env.paths), installer: installer, preferences: UserDefaultsPreferences(),
                          loginItem: SMLoginItem(), statusLine: installer.install(resolution: nil))
        Task { await store.refresh() }
        let poller = RepeatingTask(interval: pollInterval) { await store.refresh() }
        return Services(store: store, poller: poller)
    }
}
