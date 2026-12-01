import Foundation
import Foundation
import Testing
@testable import CCMonitor

/// Pasta pessoal temporária e isolada para cada teste.
final class TempHome {
    let url: URL
    var paths: AppPaths { AppPaths(home: url) }

    init() {
        url = FileManager.default.temporaryDirectory.appendingPathComponent("ccmonitor-tests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }
    deinit { try? FileManager.default.removeItem(at: url) }

    @discardableResult
    func write(_ text: String, to relative: String, modified: Date? = nil) -> URL {
        let file = url.appendingPathComponent(relative)
        try! FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! text.write(to: file, atomically: true, encoding: .utf8)
        if let modified { try! FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: file.path) }
        return file
    }

    func append(_ text: String, to file: URL) {
        let h = try! FileHandle(forWritingTo: file)
        defer { try? h.close() }
        _ = try! h.seekToEnd()
        try! h.write(contentsOf: Data(text.utf8))
    }
}

struct FakeProcessScanner: ProcessScanning {
    var processes: [ClaudeProcess] = []
    func scan() -> [ClaudeProcess] { processes }
}

enum Fixtures {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// JSON de status line completo, como o Claude Code entrega.
    static func statusLine(id: String = "sess-1", cwd: String = "/work/my-app", usedPercent: Double = 25,
                           window: Int = 1_000_000, fiveHour: Double? = 40, expiresAt: Double? = 1_800_003_600) -> String {
        var parts = [
            "\"session_id\": \"\(id)\"",
            "\"workspace\": {\"current_dir\": \"\(cwd)\"}",
            "\"model\": {\"display_name\": \"claude-sonnet-5-5\"}",
            "\"context_window\": {\"used_percentage\": \(usedPercent), \"context_window_size\": \(window)}",
        ]
        if let fiveHour {
            parts.append("\"rate_limits\": {\"five_hour\": {\"used_percentage\": \(fiveHour), \"resets_at\": 1800007200}, \"seven_day\": {\"used_percentage\": 10, \"resets_at\": 1800500000}}")
        }
        if let expiresAt {
            parts.append("\"prompt_cache\": {\"expires_at\": \(expiresAt), \"ttl\": \"1h\", \"hit_ratio\": 0.9, \"misses\": 1, \"last_miss_cause\": \"ttl\", \"requests\": 10, \"recache_tokens_if_cold\": 240000}")
        }
        return "{" + parts.joined(separator: ", ") + "}"
    }

    static func assistantLine(model: String = "claude-sonnet-5-5", cwd: String = "/work/my-app",
                              input: Int = 10, creation: Int = 200, read: Int = 3000) -> String {
        "{\"cwd\": \"\(cwd)\", \"message\": {\"model\": \"\(model)\", \"usage\": {\"input_tokens\": \(input), \"cache_creation_input_tokens\": \(creation), \"cache_read_input_tokens\": \(read)}}}\n"
    }

    static func compactLine(trigger: String = "auto", pre: Int = 300_000, post: Int = 40_000, at ts: String = "2026-01-02T03:04:05.678Z") -> String {
        "{\"type\": \"system\", \"subtype\": \"compact_boundary\", \"timestamp\": \"\(ts)\", \"compactMetadata\": {\"trigger\": \"\(trigger)\", \"preTokens\": \(pre), \"postTokens\": \(post)}}\n"
    }
}

// MARK: - Dublês do Store

final class FakeInstaller: StatusLineInstalling, @unchecked Sendable {
    var result: StatusLineInstaller.State
    private(set) var calls: [StatusLineInstaller.Resolution?] = []
    init(result: StatusLineInstaller.State = .ready) { self.result = result }
    func install(resolution: StatusLineInstaller.Resolution?) -> StatusLineInstaller.State {
        calls.append(resolution)
        return result
    }
}

final class FakeProvider: SnapshotProviding, @unchecked Sendable {
    var snapshot: Snapshot
    private(set) var loads = 0
    init(_ snapshot: Snapshot = Snapshot()) { self.snapshot = snapshot }
    func load() -> Snapshot { loads += 1; return snapshot }
}

final class FakeLoginItem: LoginItemControlling {
    struct Failure: Error {}
    var isEnabled: Bool
    var failing = false
    init(isEnabled: Bool = false) { self.isEnabled = isEnabled }
    func setEnabled(_ on: Bool) throws {
        if failing { throw Failure() }
        isEnabled = on
    }
}
