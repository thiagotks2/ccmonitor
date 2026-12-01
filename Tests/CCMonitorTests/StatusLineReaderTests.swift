import Foundation
import Testing
@testable import CCMonitor

@Suite struct StatusLineReaderTests {
    private let home = TempHome()
    private func reader() -> StatusLineReader { StatusLineReader(sessionsDir: home.paths.sessionsDir, now: { Fixtures.now }) }
    private func recent(_ seconds: TimeInterval = 10) -> Date { Fixtures.now.addingTimeInterval(-seconds) }

    @Test func readsSessionAndLimits() throws {
        home.write(Fixtures.statusLine(), to: ".ccmonitor/sessions/sess-1.json", modified: recent())
        let r = reader().read()
        let s = try #require(r.sessions.first)
        #expect(s.id == "sess-1")
        #expect(s.project == "my-app")
        #expect(s.model == "Sonnet 5.5")
        #expect(s.contextWindow == 1_000_000)
        #expect(s.contextTokens == 250_000)
        #expect(s.cwd == "/work/my-app")
        #expect(s.cache != nil)
        #expect(r.fiveHour?.percent == 40)
        #expect(r.weekly?.percent == 10)
    }

    @Test func ignoresStaleFilesAndInvalidJSON() {
        home.write(Fixtures.statusLine(id: "old"), to: ".ccmonitor/sessions/old.json", modified: recent(13 * 3600))
        home.write("not json", to: ".ccmonitor/sessions/bad.json", modified: recent())
        home.write(Fixtures.statusLine(id: "x"), to: ".ccmonitor/sessions/ignored.txt", modified: recent())
        #expect(reader().read().sessions.isEmpty)
    }

    @Test func missingDirectoryIsEmpty() {
        #expect(reader().read() == StatusLineReader.Result())
    }

    @Test func fileNameIsFallbackId() throws {
        home.write("{\"workspace\": {\"current_dir\": \"/p/q\"}}", to: ".ccmonitor/sessions/from-file.json", modified: recent())
        let s = try #require(reader().read().sessions.first)
        #expect(s.id == "from-file")
        #expect(s.contextTokens == 0)
        #expect(s.contextWindow == DataSourceConfig().defaultWindow)
        #expect(s.cache == nil)
    }

    @Test func limitsComeFromNewestFileThatHasThem() {
        home.write(Fixtures.statusLine(id: "a", fiveHour: 11), to: ".ccmonitor/sessions/a.json", modified: recent(500))
        home.write(Fixtures.statusLine(id: "b", fiveHour: 77), to: ".ccmonitor/sessions/b.json", modified: recent(100))
        home.write(Fixtures.statusLine(id: "c", fiveHour: nil), to: ".ccmonitor/sessions/c.json", modified: recent(5))
        #expect(reader().read().fiveHour?.percent == 77)
    }
}
