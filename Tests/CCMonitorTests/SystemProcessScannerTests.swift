import Foundation
import Testing
@testable import CCMonitor

@Suite struct SystemProcessScannerTests {
    private let uuid = "123e4567-e89b-12d3-a456-426614174000"

    @Test func nativeBinaryIsASession() {
        #expect(SystemProcessScanner.isClaudeSession(execPath: "/Users/x/.local/share/claude/versions/2.1.334", args: ["claude"]))
        #expect(SystemProcessScanner.isClaudeSession(execPath: "/opt/bin/claude", args: ["/opt/bin/claude", "--resume", uuid]))
    }

    @Test func npmInstallRunsThroughNode() {
        #expect(SystemProcessScanner.isClaudeSession(execPath: "/usr/bin/node", args: ["node", "/lib/node_modules/@anthropic-ai/claude-code/cli.js"]))
        #expect(!(SystemProcessScanner.isClaudeSession(execPath: "/usr/bin/node", args: ["node", "server.js"])))
    }

    @Test func helpersAreNotSessions() {
        #expect(!(SystemProcessScanner.isClaudeSession(execPath: "/opt/bin/claude", args: ["claude", "--chrome-native-host"])))
        #expect(!(SystemProcessScanner.isClaudeSession(execPath: "/opt/bin/claude", args: ["claude", "mcp", "serve"])))
    }

    @Test func sessionIdFlags() {
        #expect(SystemProcessScanner.sessionId(in: ["claude", "--resume", uuid]) == uuid)
        #expect(SystemProcessScanner.sessionId(in: ["claude", "-r", uuid]) == uuid)
        #expect(SystemProcessScanner.sessionId(in: ["claude", "--session-id", uuid]) == uuid)
        #expect(SystemProcessScanner.sessionId(in: ["claude", "--resume=\(uuid)"]) == uuid)
    }

    @Test func sessionIdRejectsNonUUIDs() {
        #expect(SystemProcessScanner.sessionId(in: ["claude", "--resume", "my-title"]) == nil)
        #expect(SystemProcessScanner.sessionId(in: ["claude", "--resume"]) == nil)
        #expect(SystemProcessScanner.sessionId(in: ["claude"]) == nil)
    }
}
