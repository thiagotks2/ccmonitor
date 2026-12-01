import Foundation
import Testing
@testable import CCMonitor

@Suite struct DataSourceTests {
    private let home = TempHome()
    private let recent = Fixtures.now.addingTimeInterval(-30)

    private func dataSource(_ processes: [ClaudeProcess] = []) -> DataSource {
        DataSource(paths: home.paths, scanner: FakeProcessScanner(processes: processes), now: { Fixtures.now })
    }

    @Test func emptyHomeGivesEmptySnapshot() {
        #expect(dataSource().load() == Snapshot())
    }

    @Test func statusLineWinsOverTranscriptForTheSameSession() {
        home.write(Fixtures.statusLine(id: "s1", usedPercent: 50), to: ".ccmonitor/sessions/s1.json", modified: recent)
        home.write(Fixtures.assistantLine(), to: ".claude/projects/p/s1.jsonl", modified: recent)
        let snap = dataSource().load()
        #expect(snap.sessions.count == 1)
        #expect(snap.sessions[0].contextTokens == 500_000)
    }

    @Test func transcriptOnlySessionsAreIncluded() {
        home.write(Fixtures.assistantLine(), to: ".claude/projects/p/only.jsonl", modified: recent)
        #expect(dataSource().load().sessions.map(\.id) == ["only"])
    }

    @Test func sessionsAreSortedNewestFirst() {
        home.write(Fixtures.statusLine(id: "old"), to: ".ccmonitor/sessions/old.json", modified: recent.addingTimeInterval(-1000))
        home.write(Fixtures.statusLine(id: "new"), to: ".ccmonitor/sessions/new.json", modified: recent)
        #expect(dataSource().load().sessions.map(\.id) == ["new", "old"])
    }

    @Test func limitsAreCopiedToTheSnapshot() {
        home.write(Fixtures.statusLine(fiveHour: 61), to: ".ccmonitor/sessions/s.json", modified: recent)
        let snap = dataSource().load()
        #expect(snap.fiveHour?.percent == 61)
        #expect(snap.weekly?.percent == 10)
    }

    @Test func noClaudeProcessMeansNoActiveSession() {
        home.write(Fixtures.statusLine(), to: ".ccmonitor/sessions/s.json", modified: recent)
        #expect(dataSource().load().active == nil)
    }

    @Test func activeSessionGetsCompactionHistory() {
        home.write(Fixtures.statusLine(id: "s1", cwd: "/work/my-app"), to: ".ccmonitor/sessions/s1.json", modified: recent)
        home.write(Fixtures.assistantLine() + Fixtures.compactLine(), to: ".claude/projects/p/s1.jsonl", modified: recent)
        let snap = dataSource([ClaudeProcess(cwd: "/work/my-app")]).load()
        #expect(snap.active?.id == "s1")
        #expect(snap.active?.compaction?.count == 1)
    }

    @Test func activeSessionWithoutTranscriptHasNoCompaction() {
        home.write(Fixtures.statusLine(cwd: "/work/my-app"), to: ".ccmonitor/sessions/s1.json", modified: recent)
        #expect(dataSource([ClaudeProcess(cwd: "/work/my-app")]).load().active?.compaction == nil)
    }

    @Test func demoProviderIsDeterministicallyShaped() {
        let snap = DemoSnapshotProvider().load()
        #expect(snap.active?.project == "my-app")
        #expect(!(snap.others.isEmpty))
        #expect(snap.fiveHour != nil)
    }
}
