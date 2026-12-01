import Foundation
import Testing
@testable import CCMonitor

@Suite struct LiveSessionMarkerTests {
    private func session(_ id: String, cwd: String) -> SessionInfo {
        SessionInfo(id: id, project: id, model: "", contextTokens: 1, contextWindow: 10, updated: Fixtures.now, cwd: cwd)
    }
    private func mark(_ sessions: [SessionInfo], _ processes: [ClaudeProcess]) -> [String] {
        LiveSessionMarker(scanner: FakeProcessScanner(processes: processes)).mark(sessions).filter(\.live).map(\.id)
    }

    @Test func noProcessesMeansNothingIsLive() {
        #expect(mark([session("a", cwd: "/p")], []) == [])
    }

    @Test func processMarksTheFirstSessionOfItsDirectory() {
        #expect(mark([session("newer", cwd: "/p"), session("older", cwd: "/p")], [ClaudeProcess(cwd: "/p")]) == ["newer"])
    }

    @Test func twoProcessesInTheSameDirectoryMarkTwoSessions() {
        let procs = [ClaudeProcess(cwd: "/p"), ClaudeProcess(cwd: "/p")]
        #expect(mark([session("a", cwd: "/p"), session("b", cwd: "/p"), session("c", cwd: "/p")], procs) == ["a", "b"])
    }

    @Test func resumeMarksExactlyThatSession() {
        let procs = [ClaudeProcess(cwd: "/p", sessionId: "older")]
        #expect(mark([session("newer", cwd: "/p"), session("older", cwd: "/p")], procs) == ["older"])
    }

    @Test func resumedSessionConsumesTheDirectoryQuota() {
        let procs = [ClaudeProcess(cwd: "/p", sessionId: "older"), ClaudeProcess(cwd: "/p")]
        #expect(mark([session("newer", cwd: "/p"), session("older", cwd: "/p")], procs) == ["newer", "older"])
    }

    @Test func otherDirectoriesStayNotLive() {
        #expect(mark([session("a", cwd: "/p"), session("b", cwd: "/q")], [ClaudeProcess(cwd: "/q")]) == ["b"])
    }

    @Test func sessionsWithoutCwdAreNeverMarkedByDirectory() {
        #expect(mark([session("a", cwd: "")], [ClaudeProcess(cwd: "")]) == [])
    }

    @Test func symlinkedDirectoriesMatch() throws {
        let home = TempHome()
        let real = home.url.appendingPathComponent("real")
        try FileManager.default.createDirectory(at: real, withIntermediateDirectories: true)
        let link = home.url.appendingPathComponent("link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)
        #expect(mark([session("a", cwd: link.path)], [ClaudeProcess(cwd: real.path)]) == ["a"])
    }
}
