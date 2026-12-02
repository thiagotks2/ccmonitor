import Foundation
import Testing
@testable import CCMonitor

@Suite struct HeatScaleTests {
    @Test func endpointsAndStops() {
        #expect(HeatScale.hue(0) == 0.60)
        #expect(HeatScale.hue(40) == 0.52)
        #expect(abs(HeatScale.hue(65) - 0.15) < 1e-9)
        #expect(abs(HeatScale.hue(85) - 0.07) < 1e-9)
        #expect(abs(HeatScale.hue(100) - 0.0) < 1e-9)
    }

    @Test func clampsOutOfRange() {
        #expect(HeatScale.hue(-50) == HeatScale.hue(0))
        #expect(abs(HeatScale.hue(500) - HeatScale.hue(100)) < 1e-9)
    }

    @Test func interpolatesBetweenStops() {
        #expect(abs(HeatScale.hue(20) - 0.56) < 1e-9)   // meio entre 0.60 e 0.52
    }

    @Test func hueNeverIncreasesAsItGetsHotter() {
        let hues = stride(from: 0.0, through: 100.0, by: 5).map(HeatScale.hue)
        #expect(zip(hues, hues.dropFirst()).allSatisfy { $0 >= $1 })
    }
}

@Suite struct LimitTextTests {
    private let now = Fixtures.now
    private func limit(in seconds: TimeInterval?) -> Limit { Limit(percent: 10, resetsAt: seconds.map { now.addingTimeInterval($0) }) }
    private var inWord: String { L.t("em", "in") }

    @Test func noResetTimeIsEmpty() {
        #expect(LimitText.resetText(nil, now: now) == "")
        #expect(LimitText.resetText(limit(in: nil), now: now) == "")
        #expect(LimitText.detail(limit(in: nil), weekly: false, now: now) == "")
    }

    @Test func hoursAndMinutes() {
        #expect(LimitText.resetText(limit(in: 2 * 3600 + 10 * 60 + 5), now: now) == "\(inWord) 2h 10min")
        #expect(LimitText.resetText(limit(in: 59), now: now) == "\(inWord) 0h 0min")
    }

    @Test func daysAndHoursFromTwentyFourHours() {
        #expect(LimitText.resetText(limit(in: 24 * 3600), now: now) == "\(inWord) 1d 0h")
        #expect(LimitText.resetText(limit(in: 3 * 86400 + 4 * 3600), now: now) == "\(inWord) 3d 4h")
    }

    @Test func pastResetShowsRenewing() {
        #expect(LimitText.resetText(limit(in: -1), now: now) == L.t("Renovando…", "Renewing…"))
        #expect(LimitText.detail(limit(in: -1), weekly: true, now: now) == L.t("Renovando…", "Renewing…"))
    }

    @Test func detailCombinesClockAndRelativeTime() {
        let l = limit(in: 3600)
        let text = LimitText.detail(l, weekly: false, now: now)
        #expect(text.hasPrefix(L.t("Renova ", "Resets ")))
        #expect(text.hasSuffix(" · \(inWord) 1h 0min"))
    }
}

@Suite struct CompactionTextTests {
    @Test func neverCompacted() {
        #expect(CompactionText.text(Compaction()) == L.t("Ainda não compactada", "Not compacted yet"))
    }

    @Test func fullDescription() {
        let c = Compaction(count: 2, lastAt: Fixtures.now, trigger: "auto", pre: 368_000, post: 46_000)
        let text = CompactionText.text(c, now: Fixtures.now)
        #expect(text.hasPrefix(L.t("Compactada 2×", "Compacted 2×")))
        #expect(text.contains(L.t("(automática)", "(auto)")))
        #expect(text.hasSuffix("368k → 46k"))
    }

    @Test func manualTriggerAndMissingDetails() {
        let text = CompactionText.text(Compaction(count: 1, lastAt: nil, trigger: "manual", pre: nil, post: nil))
        #expect(text == L.t("Compactada 1×", "Compacted 1×") + " (manual)")
    }
}

@Suite struct StatusLineHintTests {
    private let limits = Snapshot(fiveHour: Limit(percent: 1, resetsAt: nil))

    @Test func noHintWhenLimitsArePresent() {
        #expect(StatusLineHint.limitsHint(snapshot: limits, state: .ready) == nil)
    }

    @Test func noHintForConflictBecauseTheTileExplainsIt() {
        #expect(StatusLineHint.limitsHint(snapshot: Snapshot(), state: .conflict("x")) == nil)
    }

    @Test func hintWhenThereIsNoData() {
        #expect(StatusLineHint.limitsHint(snapshot: Snapshot(), state: .ready) == StatusLineHint.text(.ready))
        #expect(StatusLineHint.limitsHint(snapshot: Snapshot(), state: .noClaudeCode) == StatusLineHint.text(.noClaudeCode))
    }

    @Test func everyStateHasADistinctMessage() {
        let states: [StatusLineInstaller.State] = [.ready, .conflict("c"), .noClaudeCode, .unavailable, .failed("boom")]
        #expect(Set(states.map(StatusLineHint.text)).count == states.count)
        #expect(StatusLineHint.text(.failed("boom")).hasSuffix("boom"))
    }
}

@Suite struct DateTextTests {
    @Test func sameDayHasNoWeekdayButOtherDaysDo() {
        let now = Fixtures.now
        let today = DateText.clock(now.addingTimeInterval(60), now: now)
        let later = DateText.clock(now.addingTimeInterval(3 * 86400), now: now)
        #expect(later.count > today.count)
    }

    @Test func alwaysWithDayAndLongDay() {
        let now = Fixtures.now
        let short = DateText.clock(now, alwaysWithDay: true, now: now)
        let long = DateText.clock(now, alwaysWithDay: true, longDay: true, now: now)
        #expect(short.count > DateText.clock(now, now: now).count)
        #expect(long.count >= short.count)
    }
}
