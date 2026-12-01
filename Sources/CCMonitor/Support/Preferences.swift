import Foundation

/// O que aparece na barra de menu (todos ligados por padrão).
struct MenuBarPreferences: Equatable {
    var showContext = true
    var showFiveHour = true
    var showWeekly = true
    /// Tempo restante do cache no texto da barra.
    var showCache = true
    /// Cor do ícone (mascote) segue a temperatura do cache.
    var showCacheTemp = true
}

/// Onde as preferências ficam guardadas.
protocol PreferencesStoring: AnyObject {
    func loadMenuBar() -> MenuBarPreferences
    func saveMenuBar(_ prefs: MenuBarPreferences)
    var statusLineDismissed: Bool { get set }
}

/// Persistência real (UserDefaults; as chaves são as mesmas das versões anteriores).
final class UserDefaultsPreferences: PreferencesStoring {
    private let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    private func flag(_ key: String) -> Bool { defaults.object(forKey: key) as? Bool ?? true }

    func loadMenuBar() -> MenuBarPreferences {
        MenuBarPreferences(showContext: flag("showContext"), showFiveHour: flag("showFiveHour"), showWeekly: flag("showWeekly"),
                           showCache: flag("showCache"), showCacheTemp: flag("showCacheTemp"))
    }
    func saveMenuBar(_ p: MenuBarPreferences) {
        defaults.set(p.showContext, forKey: "showContext")
        defaults.set(p.showFiveHour, forKey: "showFiveHour")
        defaults.set(p.showWeekly, forKey: "showWeekly")
        defaults.set(p.showCache, forKey: "showCache")
        defaults.set(p.showCacheTemp, forKey: "showCacheTemp")
    }
    var statusLineDismissed: Bool {
        get { defaults.bool(forKey: "statusLineDismissed") }
        set { defaults.set(newValue, forKey: "statusLineDismissed") }
    }
}

/// Só em memória: modo demo (nunca grava preferências) e testes.
final class InMemoryPreferences: PreferencesStoring {
    private var menuBar: MenuBarPreferences
    var statusLineDismissed = false
    init(menuBar: MenuBarPreferences = MenuBarPreferences()) { self.menuBar = menuBar }
    func loadMenuBar() -> MenuBarPreferences { menuBar }
    func saveMenuBar(_ prefs: MenuBarPreferences) { menuBar = prefs }
}
