import Combine
import Foundation
import os

/// Estado observável do app (o que as views e a barra de menu mostram). Sem I/O próprio:
/// dados, instalador, preferências e login item chegam injetados.
@MainActor
final class Store: ObservableObject {
    @Published private(set) var snapshot: Snapshot
    @Published private(set) var statusLine: StatusLineInstaller.State
    @Published private(set) var statusLineDismissed: Bool
    @Published var menuBar: MenuBarPreferences { didSet { preferences.saveMenuBar(menuBar) } }
    @Published var flipped = false  // painel virado para mostrar os Ajustes
    @Published private(set) var launchAtLogin: Bool

    private let provider: SnapshotProviding
    private let installer: StatusLineInstalling
    private let preferences: PreferencesStoring
    private let loginItem: LoginItemControlling
    private let log = Logger(subsystem: "io.github.thiagotks2.ccmonitor", category: "store")

    init(provider: SnapshotProviding, installer: StatusLineInstalling, preferences: PreferencesStoring, loginItem: LoginItemControlling,
         snapshot: Snapshot = Snapshot(), statusLine: StatusLineInstaller.State) {
        self.provider = provider
        self.installer = installer
        self.preferences = preferences
        self.loginItem = loginItem
        self.snapshot = snapshot
        self.statusLine = statusLine
        statusLineDismissed = preferences.statusLineDismissed
        menuBar = preferences.loadMenuBar()
        launchAtLogin = loginItem.isEnabled
    }

    /// Recarrega os dados (leitura de disco fora da main thread). O snapshot é sempre republicado:
    /// as views calculam tempos restantes ao desenhar e precisam redesenhar a cada ciclo.
    func refresh() async {
        // Claude Code instalado depois do CCMonitor: configura a status line sem precisar reabrir o app.
        if statusLine == .noClaudeCode { statusLine = installer.install(resolution: nil) }
        let provider = provider
        snapshot = await Task.detached { provider.load() }.value
    }

    func resolveStatusLine(_ resolution: StatusLineInstaller.Resolution) {
        statusLine = installer.install(resolution: resolution)
    }

    func dismissStatusLine() {
        statusLineDismissed = true
        preferences.statusLineDismissed = true
    }

    func setLaunchAtLogin(_ on: Bool) {
        do { try loginItem.setEnabled(on) } catch { log.error("Launch at login failed: \(error.localizedDescription, privacy: .public)") }
        launchAtLogin = loginItem.isEnabled
    }
}
