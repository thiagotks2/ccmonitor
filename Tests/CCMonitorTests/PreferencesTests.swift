import Foundation
import Testing
@testable import CCMonitor

@Suite struct PreferencesTests {
    private func defaults() -> UserDefaults {
        let name = "ccmonitor-tests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func everythingIsOnByDefault() {
        let p = UserDefaultsPreferences(defaults: defaults())
        #expect(p.loadMenuBar() == MenuBarPreferences())
        #expect(!p.statusLineDismissed)
    }

    @Test func roundTrip() {
        let d = defaults()
        let a = UserDefaultsPreferences(defaults: d)
        a.saveMenuBar(MenuBarPreferences(showContext: false, showFiveHour: true, showWeekly: false, showCache: true, showCacheTemp: false))
        a.statusLineDismissed = true
        let b = UserDefaultsPreferences(defaults: d)
        #expect(b.loadMenuBar() == MenuBarPreferences(showContext: false, showFiveHour: true, showWeekly: false, showCache: true, showCacheTemp: false))
        #expect(b.statusLineDismissed)
    }

    @Test func usesTheKeysOfEarlierVersions() {
        let d = defaults()
        d.set(false, forKey: "showContext")
        #expect(UserDefaultsPreferences(defaults: d).loadMenuBar().showContext == false)
    }

    @Test func inMemoryNeverTouchesDefaults() {
        let p = InMemoryPreferences()
        p.saveMenuBar(MenuBarPreferences(showContext: false))
        #expect(p.loadMenuBar().showContext == false)
    }
}
