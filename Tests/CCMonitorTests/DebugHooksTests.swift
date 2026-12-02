import Testing
@testable import CCMonitor

@MainActor
@Suite struct DebugHooksTests {
    @Test func parsesTwoNumbers() {
        let p = DebugHooks.parsePoint("120 48.5\n")
        #expect(p?.0 == 120)
        #expect(p?.1 == 48.5)
    }

    @Test func rejectsWrongShapes() {
        #expect(DebugHooks.parsePoint("") == nil)
        #expect(DebugHooks.parsePoint("12") == nil)
        #expect(DebugHooks.parsePoint("1 2 3") == nil)
        #expect(DebugHooks.parsePoint("a b") == nil)
    }
}
