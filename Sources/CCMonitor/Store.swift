import SwiftUI
import ServiceManagement

@MainActor
final class Store: ObservableObject {
    static let demo = ProcessInfo.processInfo.environment["CCMONITOR_DEMO"] == "1"
    @Published var snapshot = Store.demo ? Snapshot.demo() : Snapshot()
    @Published var statusLine: StatusLineInstaller.State = Store.demo ? .ready : StatusLineInstaller.install()
    @Published var statusLineDismissed = UserDefaults.standard.bool(forKey: "statusLineDismissed")
    // O que aparece na barra de menu (persistido)
    @Published var showContext = Store.pref("showContext") { didSet { UserDefaults.standard.set(showContext, forKey: "showContext") } }
    @Published var showFiveHour = Store.pref("showFiveHour") { didSet { UserDefaults.standard.set(showFiveHour, forKey: "showFiveHour") } }
    @Published var showWeekly = Store.pref("showWeekly") { didSet { UserDefaults.standard.set(showWeekly, forKey: "showWeekly") } }
    @Published var showCacheTemp = Store.pref("showCacheTemp") { didSet { UserDefaults.standard.set(showCacheTemp, forKey: "showCacheTemp") } }
    private static func pref(_ key: String) -> Bool { demo ? true : (UserDefaults.standard.object(forKey: key) as? Bool ?? true) }
    @Published var flipped = false  // painel virado para mostrar os Ajustes
    @Published var launchAtLogin = SMAppService.mainApp.status == .enabled

    func resolveStatusLine(_ r: StatusLineInstaller.Resolution) { statusLine = StatusLineInstaller.install(resolution: r) }
    func dismissStatusLine() {
        statusLineDismissed = true
        UserDefaults.standard.set(true, forKey: "statusLineDismissed")
    }

    func setLaunchAtLogin(_ on: Bool) {
        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } } catch {}
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
    private let source = DataSource()
    private var timer: Timer?

    init() {
        if Store.demo { return }  // modo demo: dados fixos, sem leitura nem timer
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }
    func refresh() {
        let s = source
        Task.detached {
            let snap = s.load()
            await MainActor.run { self.snapshot = snap }
        }
    }
}
