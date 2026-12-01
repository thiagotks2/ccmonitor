import Foundation

extension Snapshot {
    /// Dados fictícios (CCMONITOR_DEMO=1) para gerar as imagens do README sem expor dados reais.
    static func demo() -> Snapshot {
        let now = Date()
        func s(_ name: String, _ model: String, _ tokens: Int, cache: CacheInfo?, compaction: Compaction? = nil) -> SessionInfo {
            SessionInfo(id: name, project: name, model: model, contextTokens: tokens, contextWindow: 1_000_000,
                        updated: now, cache: cache, compaction: compaction, live: name == "my-app")
        }
        func cache(_ remaining: TimeInterval) -> CacheInfo {
            CacheInfo(expiresAt: now.addingTimeInterval(remaining), ttl: 3600, recacheTokens: 240_000,
                      hitRatio: 0.98, misses: 0, lastMissCause: nil, requests: 62)
        }
        var snap = Snapshot()
        snap.sessions = [
            s("my-app", "Sonnet 5.5", 240_000, cache: cache(48 * 60),
              compaction: Compaction(count: 2, lastAt: now.addingTimeInterval(-7200), trigger: "auto", pre: 368_000, post: 46_000)),
            s("api-server", "Opus 5.5", 180_000, cache: cache(20 * 60)),
            s("landing-page", "Sonnet 5.5", 610_000, cache: cache(-15 * 60)),
            s("docs-site", "Haiku 5.5", 90_000, cache: cache(55 * 60)),
        ]
        snap.fiveHour = Limit(percent: 38, resetsAt: now.addingTimeInterval(2 * 3600 + 10 * 60))
        snap.weekly = Limit(percent: 52, resetsAt: now.addingTimeInterval(3 * 86400 + 4 * 3600))
        return snap
    }
}
