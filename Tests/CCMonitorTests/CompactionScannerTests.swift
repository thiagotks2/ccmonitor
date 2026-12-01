import Foundation
import Testing
@testable import CCMonitor

@Suite struct CompactionScannerTests {
    private let home = TempHome()

    @Test func countsCompactionsAndKeepsTheLastOne() throws {
        let url = home.write(Fixtures.assistantLine() + Fixtures.compactLine(trigger: "manual", pre: 1, post: 2)
                             + Fixtures.assistantLine() + Fixtures.compactLine(trigger: "auto", pre: 300_000, post: 40_000), to: "t.jsonl")
        let c = try #require(CompactionScanner().scan(url))
        #expect(c.count == 2)
        #expect(c.trigger == "auto")
        #expect(c.pre == 300_000)
        #expect(c.post == 40_000)
        #expect(c.lastAt != nil)
    }

    @Test func noCompactions() throws {
        let url = home.write(Fixtures.assistantLine(), to: "t.jsonl")
        #expect(try #require(CompactionScanner().scan(url)) == Compaction())
    }

    @Test func missingFileIsNil() {
        #expect(CompactionScanner().scan(home.url.appendingPathComponent("nope.jsonl")) == nil)
    }

    @Test func ignoresLinesThatOnlyMentionTheWord() throws {
        let url = home.write("{\"type\":\"assistant\",\"text\":\"compact_boundary appears here\"}\n", to: "t.jsonl")
        #expect(try #require(CompactionScanner().scan(url)).count == 0)
    }

    @Test func incrementalScanOnlyAddsNewRecords() throws {
        let scanner = CompactionScanner()
        let url = home.write(Fixtures.compactLine(), to: "t.jsonl")
        #expect(try #require(scanner.scan(url)).count == 1)
        #expect(try #require(scanner.scan(url)).count == 1)   // sem bytes novos: não recontar
        home.append(Fixtures.compactLine(), to: url)
        #expect(try #require(scanner.scan(url)).count == 2)
    }

    @Test func partialLastLineIsCompletedOnNextScan() throws {
        let scanner = CompactionScanner()
        let line = Fixtures.compactLine()
        let half = line.index(line.startIndex, offsetBy: line.count / 2)
        let url = home.write(String(line[..<half]), to: "t.jsonl")
        #expect(try #require(scanner.scan(url)).count == 0)
        home.append(String(line[half...]), to: url)
        #expect(try #require(scanner.scan(url)).count == 1)
    }

    @Test func truncatedFileIsRescannedFromTheStart() throws {
        let scanner = CompactionScanner()
        let url = home.write(Fixtures.compactLine() + Fixtures.compactLine(), to: "t.jsonl")
        #expect(try #require(scanner.scan(url)).count == 2)
        try Fixtures.compactLine().write(to: url, atomically: true, encoding: .utf8)
        #expect(try #require(scanner.scan(url)).count == 1)
    }

    @Test func smallChunksGiveTheSameResultAsOneBigChunk() throws {
        let text = (0..<12).map { _ in Fixtures.assistantLine() + Fixtures.compactLine() }.joined()
        let url = home.write(text, to: "t.jsonl")
        let small = try #require(CompactionScanner(chunkBytes: 37).scan(url))
        let big = try #require(CompactionScanner().scan(url))
        #expect(small == big)
        #expect(big.count == 12)
    }
}
