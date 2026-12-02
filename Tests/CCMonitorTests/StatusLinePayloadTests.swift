import Foundation
import Testing
@testable import CCMonitor

@Suite struct StatusLinePayloadTests {
    private func decode(_ json: String) throws -> StatusLinePayload {
        try JSONDecoder().decode(StatusLinePayload.self, from: Data(json.utf8))
    }

    @Test func decodesFullPayload() throws {
        let p = try decode(Fixtures.statusLine())
        #expect(p.sessionId == "sess-1")
        #expect(p.projectDir == "/work/my-app")
        #expect(p.model?.displayName == "claude-sonnet-5-5")
        #expect(p.contextWindow?.usedPercentage == 25)
        #expect(p.contextWindow?.contextWindowSize == 1_000_000)
        #expect(p.rateLimits?.fiveHour?.usedPercentage == 40)
        #expect(p.promptCache?.ttl == "1h")
    }

    @Test func emptyObjectDecodesToAllNil() throws {
        let p = try decode("{}")
        #expect(p.sessionId == nil)
        #expect(p.contextWindow == nil)
        #expect(p.projectDir == "")
    }

    @Test func projectDirFallsBackToCwd() throws {
        #expect(try decode("{\"cwd\": \"/a/b\"}").projectDir == "/a/b")
        #expect(try decode("{\"cwd\": \"/a/b\", \"workspace\": {\"current_dir\": \"/c\"}}").projectDir == "/c")
    }

    @Test func wrongTypesBecomeNilInsteadOfFailing() throws {
        let p = try decode("{\"session_id\": 42, \"model\": \"oops\", \"context_window\": {\"used_percentage\": \"x\"}, \"workspace\": {\"current_dir\": \"/ok\"}}")
        #expect(p.sessionId == nil)
        #expect(p.model == nil)
        #expect(p.contextWindow == nil)
        #expect(p.projectDir == "/ok")
    }

    @Test func epochSecondsMillisecondsAndISO() throws {
        let seconds = try decode("{\"rate_limits\": {\"five_hour\": {\"used_percentage\": 1, \"resets_at\": 1800000000}}}")
        let millis = try decode("{\"rate_limits\": {\"five_hour\": {\"used_percentage\": 1, \"resets_at\": 1800000000000}}}")
        let iso = try decode("{\"rate_limits\": {\"five_hour\": {\"used_percentage\": 1, \"resets_at\": \"2027-01-15T08:00:00Z\"}}}")
        #expect(seconds.rateLimits?.fiveHour?.resetsAt?.date == Date(timeIntervalSince1970: 1_800_000_000))
        #expect(millis.rateLimits?.fiveHour?.resetsAt?.date == Date(timeIntervalSince1970: 1_800_000_000))
        #expect(iso.rateLimits?.fiveHour?.resetsAt?.date == Date(timeIntervalSince1970: 1_800_000_000))
    }

    @Test func limitRequiresPercentage() throws {
        let p = try decode("{\"rate_limits\": {\"five_hour\": {\"resets_at\": 1}, \"seven_day\": {\"used_percentage\": 12.5}}}")
        #expect(Limit(p.rateLimits?.fiveHour) == nil)
        #expect(Limit(p.rateLimits?.sevenDay) == Limit(percent: 12.5, resetsAt: nil))
    }

    @Test func cacheInfoMapping() throws {
        let info = try #require(CacheInfo(try decode(Fixtures.statusLine()).promptCache))
        #expect(info.ttl == 3600)
        #expect(info.expiresAt == Date(timeIntervalSince1970: 1_800_003_600))
        #expect(info.recacheTokens == 240_000)
        #expect(info.misses == 1)
        #expect(info.lastMissCause == "ttl")
    }

    @Test func cacheSurvivesAnObjectShapedMissCause() throws {
        let json = "{\"prompt_cache\": {\"expires_at\": 100, \"ttl\": \"1h\", \"misses\": 1, \"last_miss_cause\": {\"causes\": [\"likely_server_side\"]}}}"
        let info = try #require(CacheInfo(try decode(json).promptCache))
        #expect(info.lastMissCause == "likely_server_side")
        #expect(info.misses == 1)
    }

    @Test func cacheSurvivesAWronglyTypedField() throws {
        let info = try #require(CacheInfo(try decode("{\"prompt_cache\": {\"expires_at\": 100, \"requests\": \"many\"}}").promptCache))
        #expect(info.requests == nil)
    }

    @Test func cacheInfoNeedsExpiryAndDefaultsTTLToFiveMinutes() throws {
        #expect(CacheInfo(try decode("{\"prompt_cache\": {\"ttl\": \"1h\"}}").promptCache) == nil)
        let info = try #require(CacheInfo(try decode("{\"prompt_cache\": {\"expires_at\": 100}}").promptCache))
        #expect(info.ttl == 300)
        #expect(info.misses == 0)
    }
}
