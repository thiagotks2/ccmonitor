import Foundation
import Testing
@testable import CCMonitor

@Suite struct CacheInfoTests {
    private let now = Fixtures.now
    private func cache(remaining: TimeInterval, ttl: TimeInterval = 3600) -> CacheInfo {
        CacheInfo(expiresAt: now.addingTimeInterval(remaining), ttl: ttl)
    }

    @Test func parseTTL() {
        #expect(CacheInfo.parseTTL("1h") == 3600)
        #expect(CacheInfo.parseTTL("2h") == 7200)
        #expect(CacheInfo.parseTTL("5m") == 300)
        #expect(CacheInfo.parseTTL("30s") == 30)
        #expect(CacheInfo.parseTTL("garbage") == 300)
    }

    @Test func warmAndCold() {
        #expect(cache(remaining: 60).isWarm(at: now))
        #expect(!(cache(remaining: -1).isWarm(at: now)))
        #expect(!(cache(remaining: 0).isWarm(at: now)))
    }

    @Test func fractionIsClampedAndZeroWhenCold() {
        #expect(abs((cache(remaining: 1800).fraction(at: now)) - (0.5)) < 1e-9)
        #expect(cache(remaining: 7200).fraction(at: now) == 1)
        #expect(cache(remaining: -10).fraction(at: now) == 0)
    }

    @Test func heatPercentScalesToMaxHeat() {
        #expect(abs((cache(remaining: 3600).heatPercent(at: now)) - (CacheInfo.maxHeat)) < 1e-9)
        #expect(abs((cache(remaining: 1800).heatPercent(at: now)) - (CacheInfo.maxHeat / 2)) < 1e-9)
        #expect(cache(remaining: -5).heatPercent(at: now) == 0)
    }

    @Test func zeroTTLDoesNotDivideByZero() {
        #expect(cache(remaining: 5, ttl: 0).fraction(at: now) == 1)
    }

    @Test func labelsFollowTemperature() {
        #expect(cache(remaining: 3000).label(at: now) == L.t("quente", "warm"))
        #expect(cache(remaining: 600).label(at: now) == L.t("esfriando", "cooling"))
        #expect(cache(remaining: -600).label(at: now) == L.t("frio", "cold"))
    }

    @Test func statsLine() {
        #expect(cache(remaining: 1).statsLine == nil)
        var c = cache(remaining: 1)
        c.hitRatio = 0.987; c.requests = 5
        #expect(c.statsLine == L.t("Aproveitamento 99% · nenhuma perda", "Hit rate 99% · no misses"))
        c.misses = 2; c.lastMissCause = "ttl"
        #expect(c.statsLine?.hasSuffix(" · ttl") == true)
    }

    @Test func costLine() {
        #expect(cache(remaining: 1).costLine == nil)
        var c = cache(remaining: 1)
        c.recacheTokens = 240_000
        #expect(c.costLine?.contains("240k") == true)
    }
}

@Suite struct DurationTests {
    @Test func compact() {
        #expect(Dur.compact(-50) == "0m")
        #expect(Dur.compact(47 * 60) == "47m")
        #expect(Dur.compact(2 * 3600 + 9 * 60) == "2h09")
        #expect(Dur.compact(3 * 86400 + 3 * 3600) == "3d3h")
    }

    @Test func readable() {
        #expect(Dur.readable(30) == "<1min")
        #expect(Dur.readable(47 * 60) == "47min")
        #expect(Dur.readable(2 * 3600) == "2h")
        #expect(Dur.readable(3600 + 5 * 60) == "1h 5min")
    }
}

@Suite struct ModelNameTests {
    @Test func pretty() {
        #expect(Model.pretty("claude-sonnet-5-5") == "Sonnet 5.5")
        #expect(Model.pretty("claude-opus-5-5") == "Opus 5.5")
        #expect(Model.pretty("claude-haiku") == "Haiku")
        #expect(Model.pretty("claude-sonnet-4-20250514") == "Sonnet 4")
        #expect(Model.pretty("gpt-something") == "gpt-something")
        #expect(Model.pretty("") == "")
    }
}

@Suite struct SnapshotTests {
    private func session(_ id: String, tokens: Int = 100, live: Bool = false) -> SessionInfo {
        SessionInfo(id: id, project: id, model: "", contextTokens: tokens, contextWindow: 1000, updated: Fixtures.now, live: live)
    }

    @Test func activeIsFirstLiveSession() {
        let s = Snapshot(sessions: [session("a"), session("b", live: true), session("c", live: true)])
        #expect(s.active?.id == "b")
    }

    @Test func noLiveSessionMeansNoActive() {
        #expect(Snapshot(sessions: [session("a")]).active == nil)
    }

    @Test func othersExcludeActiveAndEmptyAndAreCapped() {
        let s = Snapshot(sessions: [session("live", live: true), session("empty", tokens: 0),
                                    session("a"), session("b"), session("c"), session("d")])
        #expect(s.others.map(\.id) == ["a", "b", "c"])
    }

    @Test func contextPercentIsCappedAt100() {
        #expect(session("x", tokens: 5000).contextPercent == 100)
        #expect(session("x", tokens: 250).contextPercent == 25)
    }
}
