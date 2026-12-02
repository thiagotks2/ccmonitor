import Foundation
import Testing
@testable import CCMonitor

@Suite struct LiveGraceTests {
    private func session(live: Bool) -> [SessionInfo] {
        [SessionInfo(id: "a", project: "a", model: "", contextTokens: 1, contextWindow: 10, updated: Fixtures.now, live: live)]
    }

    @Test func keepsSessionLiveBrieflyAfterAMissedScan() {
        var t = Fixtures.now
        let grace = LiveGrace(grace: 30, now: { t })
        #expect(grace.apply(session(live: true)).first?.live == true)
        t = t.addingTimeInterval(6)
        #expect(grace.apply(session(live: false)).first?.live == true)
    }

    @Test func dropsSessionAfterTheGraceExpires() {
        var t = Fixtures.now
        let grace = LiveGrace(grace: 30, now: { t })
        _ = grace.apply(session(live: true))
        t = t.addingTimeInterval(31)
        #expect(grace.apply(session(live: false)).first?.live == false)
    }

    @Test func neverMarksASessionThatWasNeverLive() {
        let grace = LiveGrace(grace: 30, now: { Fixtures.now })
        #expect(grace.apply(session(live: false)).first?.live == false)
    }
}
