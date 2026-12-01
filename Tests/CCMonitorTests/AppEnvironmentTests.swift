import Foundation
import Testing
@testable import CCMonitor

@Suite struct AppEnvironmentTests {
    private let real = URL(fileURLWithPath: "/real/home")

    @Test func defaultsAreOff() {
        let e = AppEnvironment(variables: [:], realHome: real)
        #expect(!(e.isDemo))
        #expect(!(e.isDebug))
        #expect(!(e.debugHooksEnabled))
        #expect(e.paths.home == real)
    }

    @Test func demoEnablesDebugHooks() {
        #expect(AppEnvironment(variables: ["CCMONITOR_DEMO": "1"], realHome: real).debugHooksEnabled)
    }

    @Test func homeOverrideOnlyInDebugMode() {
        #expect(AppEnvironment(variables: ["CCMONITOR_HOME": "/fake"], realHome: real).paths.home == real)
        #expect(AppEnvironment(variables: ["CCMONITOR_HOME": "/fake", "CCMONITOR_DEBUG": "1"], realHome: real).paths.home.path == "/fake")
    }

    @Test func pathsAreDerivedFromHome() {
        let p = AppPaths(home: URL(fileURLWithPath: "/h"))
        #expect(p.settingsFile.path == "/h/.claude/settings.json")
        #expect(p.projectsDir.path == "/h/.claude/projects")
        #expect(p.sessionsDir.path == "/h/.ccmonitor/sessions")
        #expect(p.statuslineScript.path == "/h/.ccmonitor/statusline.sh")
    }
}
