import Foundation
import Testing
@testable import CCMonitor

@Suite struct TranscriptReaderTests {
    private let home = TempHome()
    private func reader(config: DataSourceConfig = DataSourceConfig()) -> TranscriptReader {
        TranscriptReader(projectsDir: home.paths.projectsDir, config: config, now: { Fixtures.now })
    }
    private let recent = Fixtures.now.addingTimeInterval(-60)

    @Test func lastUsageSumsInputAndCacheTokensOfLastAssistantMessage() throws {
        let url = home.write(Fixtures.assistantLine(input: 1, creation: 1, read: 1) + Fixtures.assistantLine(input: 10, creation: 200, read: 3000),
                             to: ".claude/projects/p/s1.jsonl")
        let usage = try #require(reader().lastUsage(in: url))
        #expect(usage == TranscriptReader.Usage(tokens: 3210, model: "claude-sonnet-5-5", cwd: "/work/my-app"))
    }

    @Test func lastUsageSkipsLinesWithoutUsageAndZeroTotals() throws {
        let text = Fixtures.assistantLine(input: 5, creation: 5, read: 5) + Fixtures.assistantLine(input: 0, creation: 0, read: 0) + "{\"type\":\"user\"}\n"
        let url = home.write(text, to: ".claude/projects/p/s1.jsonl")
        #expect(try #require(reader().lastUsage(in: url)).tokens == 15)
    }

    @Test func lastUsageNilWhenNothingUsable() {
        let url = home.write("{\"type\":\"user\"}\n", to: ".claude/projects/p/s1.jsonl")
        #expect(reader().lastUsage(in: url) == nil)
    }

    @Test func lastUsageReadsOnlyTheTail() throws {
        var config = DataSourceConfig()
        config.transcriptTailBytes = 400
        let old = Fixtures.assistantLine(input: 1, creation: 1, read: 1)
        let url = home.write(String(repeating: old, count: 20), to: ".claude/projects/p/s1.jsonl")
        #expect(try #require(reader(config: config).lastUsage(in: url)).tokens == 3)
    }

    @Test func sessionsListsRecentUnknownTranscripts() throws {
        home.write(Fixtures.assistantLine(), to: ".claude/projects/-Users-x-my-app/new.jsonl", modified: recent)
        home.write(Fixtures.assistantLine(), to: ".claude/projects/-Users-x-my-app/known.jsonl", modified: recent)
        home.write(Fixtures.assistantLine(), to: ".claude/projects/-Users-x-my-app/old.jsonl", modified: Fixtures.now.addingTimeInterval(-7 * 3600))
        let sessions = reader().sessions(excluding: ["known"])
        #expect(sessions.map(\.id) == ["new"])
        let s = try #require(sessions.first)
        #expect(s.project == "my-app")
        #expect(s.model == "Sonnet 5.5")
        #expect(s.contextTokens == 3210)
        #expect(s.contextWindow == 200_000)
    }

    @Test func projectNameFallsBackToDirectoryWhenNoCwd() throws {
        home.write("{\"message\": {\"model\": \"m\", \"usage\": {\"input_tokens\": 5}}}\n", to: ".claude/projects/-Users-x-colibra/s.jsonl", modified: recent)
        #expect(try #require(reader().sessions(excluding: []).first).project == "colibra")
    }

    @Test func sameIdInTwoProjectsIsListedOnce() {
        home.write(Fixtures.assistantLine(), to: ".claude/projects/a/dup.jsonl", modified: recent)
        home.write(Fixtures.assistantLine(), to: ".claude/projects/b/dup.jsonl", modified: recent)
        #expect(reader().sessions(excluding: []).count == 1)
    }

    @Test func oneMillionWindowForLargeContextModels() {
        #expect(reader().window(forModel: "claude-opus-5-5[1m]") == 1_000_000)
        #expect(reader().window(forModel: "claude-opus-5-5") == 200_000)
    }

    @Test func transcriptURLLookup() {
        let url = home.write("{}\n", to: ".claude/projects/p2/abc.jsonl")
        #expect(reader().transcriptURL(for: "abc")?.lastPathComponent == url.lastPathComponent)
        #expect(reader().transcriptURL(for: "missing") == nil)
    }
}
