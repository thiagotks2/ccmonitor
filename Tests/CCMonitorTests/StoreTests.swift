import Foundation
import Testing
@testable import CCMonitor

@MainActor
@Suite struct StoreTests {
    private let provider = FakeProvider()
    private let installer = FakeInstaller()
    private let prefs = InMemoryPreferences()
    private let login = FakeLoginItem()

    private func makeStore(statusLine: StatusLineInstaller.State = .ready, snapshot: Snapshot = Snapshot()) -> Store {
        Store(provider: provider, installer: installer, preferences: prefs, loginItem: login, snapshot: snapshot, statusLine: statusLine)
    }
    private func session(_ id: String) -> SessionInfo {
        SessionInfo(id: id, project: id, model: "", contextTokens: 1, contextWindow: 10, updated: Fixtures.now, live: true)
    }

    @Test func startsFromInjectedState() {
        let store = makeStore(statusLine: .unavailable, snapshot: Snapshot(sessions: [session("seed")]))
        #expect(store.snapshot.sessions.map(\.id) == ["seed"])
        #expect(store.statusLine == .unavailable)
        #expect(store.menuBar == MenuBarPreferences())
        #expect(!store.flipped)
    }

    @Test func refreshPublishesTheProvidersSnapshot() async {
        provider.snapshot = Snapshot(sessions: [session("fresh")])
        let store = makeStore()
        await store.refresh()
        #expect(store.snapshot.sessions.map(\.id) == ["fresh"])
        #expect(provider.loads == 1)
    }

    @Test func refreshRetriesInstallOnlyWhileClaudeCodeIsMissing() async {
        let missing = makeStore(statusLine: .noClaudeCode)
        installer.result = .ready
        await missing.refresh()
        #expect(missing.statusLine == .ready)
        #expect(installer.calls.count == 1)

        await missing.refresh()
        #expect(installer.calls.count == 1)   // já pronto: não tenta de novo
    }

    @Test func refreshKeepsMissingStateIfStillNotInstalled() async {
        installer.result = .noClaudeCode
        let store = makeStore(statusLine: .noClaudeCode)
        await store.refresh()
        await store.refresh()
        #expect(store.statusLine == .noClaudeCode)
        #expect(installer.calls.count == 2)
    }

    @Test func resolvingAConflictRunsTheInstallerWithTheChoice() {
        let store = makeStore(statusLine: .conflict("x"))
        store.resolveStatusLine(.combine)
        #expect(installer.calls == [.combine])
        #expect(store.statusLine == .ready)
    }

    @Test func dismissingIsRememberedAcrossStores() {
        let store = makeStore(statusLine: .conflict("x"))
        #expect(!store.statusLineDismissed)
        store.dismissStatusLine()
        #expect(store.statusLineDismissed)
        #expect(makeStore().statusLineDismissed)
    }

    @Test func menuBarPreferencesArePersistedOnChange() {
        let store = makeStore()
        store.menuBar.showWeekly = false
        store.menuBar.showCache = false
        #expect(prefs.loadMenuBar().showWeekly == false)
        #expect(prefs.loadMenuBar().showCache == false)
        #expect(makeStore().menuBar.showContext)
        #expect(makeStore().menuBar.showWeekly == false)
    }

    @Test func launchAtLoginFollowsTheSystemState() {
        let store = makeStore()
        #expect(!store.launchAtLogin)
        store.setLaunchAtLogin(true)
        #expect(store.launchAtLogin)
        store.setLaunchAtLogin(false)
        #expect(!store.launchAtLogin)
    }

    @Test func launchAtLoginFailureLeavesTheRealStateVisible() {
        login.failing = true
        let store = makeStore()
        store.setLaunchAtLogin(true)
        #expect(!store.launchAtLogin)
    }
}
