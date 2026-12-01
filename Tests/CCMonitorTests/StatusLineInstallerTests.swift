import Foundation
import Testing
@testable import CCMonitor

@Suite struct StatusLineInstallerTests {
    private let home = TempHome()
    private let script: URL
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    init() {
        script = home.write("#!/bin/bash\necho hi\n", to: "bundle/statusline.sh")
        home.write("", to: ".claude/.keep")
    }

    private func installer(script: URL? = nil, useScript: Bool = true) -> StatusLineInstaller {
        StatusLineInstaller(paths: home.paths, scriptSource: useScript ? (script ?? self.script) : nil, now: { now })
    }
    private func settings() throws -> [String: Any] {
        let data = try Data(contentsOf: home.paths.settingsFile)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
    private func command() throws -> String? { (try settings()["statusLine"] as? [String: Any])?["command"] as? String }
    private func permissions(_ url: URL) throws -> Int {
        (try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? NSNumber)?.intValue ?? -1
    }
    private func backups() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: home.paths.claudeDir.path)) ?? []).filter { $0.contains("bak-ccmonitor") }
    }

    @Test func withoutClaudeCodeThereIsNothingToConfigure() throws {
        try FileManager.default.removeItem(at: home.paths.claudeDir)
        #expect(installer().install() == .noClaudeCode)
        #expect(!FileManager.default.fileExists(atPath: home.paths.ccmonitorDir.path))
    }

    @Test func withoutBundledScriptItIsUnavailable() {
        #expect(installer(useScript: false).install() == .unavailable)
    }

    @Test func freshInstallWritesSettingsAndScript() throws {
        #expect(installer().install() == .ready)
        #expect(try command() == home.paths.statuslineScript.path)
        #expect(try (settings()["statusLine"] as? [String: Any])?["type"] as? String == "command")
        #expect(try String(contentsOf: home.paths.statuslineScript).contains("echo hi"))
        #expect(backups().isEmpty)   // não havia settings.json para salvar
    }

    @Test func filesAreOwnerOnly() throws {
        home.write("{}", to: ".ccmonitor/latest.json")
        _ = installer().install()
        #expect(try permissions(home.paths.ccmonitorDir) == 0o700)
        #expect(try permissions(home.paths.sessionsDir) == 0o700)
        #expect(try permissions(home.paths.statuslineScript) == 0o700)
        #expect(try permissions(home.paths.ccmonitorDir.appendingPathComponent("latest.json")) == 0o600)
    }

    @Test func keepsOtherSettingsAndBacksUpTheOldFile() throws {
        home.write("{\"theme\": \"dark\", \"permissions\": {\"allow\": [\"Bash\"]}}", to: ".claude/settings.json")
        #expect(installer().install() == .ready)
        let s = try settings()
        #expect(s["theme"] as? String == "dark")
        #expect((s["permissions"] as? [String: Any])?["allow"] as? [String] == ["Bash"])
        #expect(backups().count == 1)
        let backup = home.paths.claudeDir.appendingPathComponent(try #require(backups().first))
        #expect(try String(contentsOf: backup).contains("\"theme\": \"dark\""))   // cópia do arquivo original
    }

    @Test func existingStatusLineIsAConflictUntilResolved() throws {
        home.write("{\"statusLine\": {\"type\": \"command\", \"command\": \"my-line.sh\"}}", to: ".claude/settings.json")
        #expect(installer().install() == .conflict("my-line.sh"))
        #expect(try command() == "my-line.sh")   // nada mudou
    }

    @Test func combineChainsTheUsersCommand() throws {
        home.write("{\"statusLine\": {\"type\": \"command\", \"command\": \"my-line.sh\"}}", to: ".claude/settings.json")
        #expect(installer().install(resolution: .combine) == .ready)
        #expect(try command() == home.paths.statuslineScript.path)
        #expect(try String(contentsOf: home.paths.chainCommand) == "my-line.sh")
        #expect(backups().count == 1)
    }

    @Test func replaceDropsAnyPreviousChain() throws {
        home.write("old", to: ".ccmonitor/chain-command")
        home.write("{\"statusLine\": {\"type\": \"command\", \"command\": \"my-line.sh\"}}", to: ".claude/settings.json")
        #expect(installer().install(resolution: .replace) == .ready)
        #expect(try command() == home.paths.statuslineScript.path)
        #expect(!FileManager.default.fileExists(atPath: home.paths.chainCommand.path))
    }

    @Test func alreadyInstalledIsIdempotentAndDoesNotBackUp() throws {
        _ = installer().install()
        let before = try Data(contentsOf: home.paths.settingsFile)
        #expect(installer().install() == .ready)
        #expect(try Data(contentsOf: home.paths.settingsFile) == before)
        #expect(backups().isEmpty)
    }

    @Test func invalidSettingsAreNeverOverwritten() throws {
        home.write("[1, 2, 3]", to: ".claude/settings.json")
        guard case .failed = installer().install() else { Issue.record("expected .failed"); return }
        #expect(try String(contentsOf: home.paths.settingsFile) == "[1, 2, 3]")
    }

    @Test func malformedJSONIsReportedAsFailure() {
        home.write("{ not json", to: ".claude/settings.json")
        guard case .failed = installer().install() else { Issue.record("expected .failed"); return }
    }

    @Test func recognisesItsOwnCommand() {
        #expect(StatusLineInstaller.isOurs("/Users/x/.ccmonitor/statusline.sh"))
        #expect(!StatusLineInstaller.isOurs("/Users/x/statusline.sh"))
        #expect(!StatusLineInstaller.isOurs("other"))
    }

    @Test func conflictFlag() {
        #expect(StatusLineInstaller.State.conflict("x").isConflict)
        #expect(!StatusLineInstaller.State.ready.isConflict)
    }
}
