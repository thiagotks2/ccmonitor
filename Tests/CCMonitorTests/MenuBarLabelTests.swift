import Foundation
import Testing
@testable import CCMonitor

@Suite struct MenuBarLabelTests {
    private let now = Fixtures.now
    private var live: SessionInfo {
        SessionInfo(id: "s", project: "p", model: "", contextTokens: 250, contextWindow: 1000, updated: now,
                    cache: CacheInfo(expiresAt: now.addingTimeInterval(47 * 60), ttl: 3600), live: true)
    }
    private var snapshot: Snapshot {
        Snapshot(sessions: [live], fiveHour: Limit(percent: 38.7, resetsAt: now.addingTimeInterval(2 * 3600 + 10 * 60)),
                 weekly: Limit(percent: 52, resetsAt: now.addingTimeInterval(3 * 86400 + 4 * 3600)))
    }
    private func text(_ s: Snapshot, _ p: MenuBarPreferences = MenuBarPreferences()) -> String { MenuBarLabel.text(s, p, now: now) }
    private func only(_ keep: WritableKeyPath<MenuBarPreferences, Bool>) -> MenuBarPreferences {
        var p = MenuBarPreferences(showContext: false, showFiveHour: false, showWeekly: false, showCache: false, showCacheTemp: false)
        p[keyPath: keep] = true
        return p
    }

    @Test func allItemsInOrderWithLabels() {
        #expect(text(snapshot) == "Cache: 47m  ·  Ctx: 25%  ·  5h: 38% ↻2h10  ·  7d: 52% ↻3d4h")
    }

    @Test func singleItemShowsOnlyTheValue() {
        #expect(text(snapshot, only(\.showContext)) == "25%")
        #expect(text(snapshot, only(\.showCache)) == "47m")
        #expect(text(snapshot, only(\.showFiveHour)) == "38% ↻2h10")
        #expect(text(snapshot, only(\.showWeekly)) == "52% ↻3d4h")
    }

    @Test func nothingEnabledIsEmpty() {
        #expect(text(snapshot, MenuBarPreferences(showContext: false, showFiveHour: false, showWeekly: false, showCache: false, showCacheTemp: true)) == "")
    }

    @Test func withoutActiveSessionOnlyLimitsRemain() {
        var s = snapshot
        s.sessions[0].live = false
        #expect(text(s) == "5h: 38% ↻2h10  ·  7d: 52% ↻3d4h")
    }

    @Test func coldCacheShowsColdWord() {
        var s = snapshot
        s.sessions[0].cache = CacheInfo(expiresAt: now.addingTimeInterval(-60), ttl: 3600)
        #expect(text(s, only(\.showCache)) == L.t("frio", "cold"))
    }

    @Test func limitWithoutResetTimeHasNoArrow() {
        var s = Snapshot()
        s.fiveHour = Limit(percent: 10, resetsAt: nil)
        #expect(text(s) == "10%")
    }

    @Test func sessionWithoutCacheDataOmitsCache() {
        var s = snapshot
        s.sessions[0].cache = nil
        #expect(text(s, only(\.showCache)) == "")
    }
}
