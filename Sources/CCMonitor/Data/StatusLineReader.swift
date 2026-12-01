import Foundation

/// Lê os snapshots que a status line grava em `~/.ccmonitor/sessions/*.json` (fonte mais precisa).
struct StatusLineReader {
    var sessionsDir: URL
    var config = DataSourceConfig()
    var now: () -> Date = Date.init

    struct Result: Equatable {
        var sessions: [SessionInfo] = []
        var fiveHour: Limit?
        var weekly: Limit?
    }

    func read() -> Result {
        var result = Result()
        var newestLimitsDate = Date.distantPast
        for url in FS.files(in: sessionsDir, ext: "json") {
            guard let mod = FS.modificationDate(url), now().timeIntervalSince(mod) < config.sessionMaxAge,
                  let data = try? Data(contentsOf: url),
                  let payload = try? JSONDecoder().decode(StatusLinePayload.self, from: data) else { continue }
            result.sessions.append(session(from: payload, updated: mod, fallbackId: url.deletingPathExtension().lastPathComponent))
            // Os limites valem para a conta toda: vêm do arquivo mais recente que os tenha.
            if payload.rateLimits != nil, mod > newestLimitsDate {
                newestLimitsDate = mod
                result.fiveHour = Limit(payload.rateLimits?.fiveHour)
                result.weekly = Limit(payload.rateLimits?.sevenDay)
            }
        }
        return result
    }

    private func session(from p: StatusLinePayload, updated: Date, fallbackId: String) -> SessionInfo {
        let window = p.contextWindow?.contextWindowSize ?? config.defaultWindow
        let tokens = p.contextWindow?.usedPercentage.map { Int($0 / 100 * Double(window)) } ?? 0
        let dir = p.projectDir
        return SessionInfo(id: p.sessionId ?? fallbackId, project: (dir as NSString).lastPathComponent,
                           model: Model.pretty(p.model?.displayName ?? ""), contextTokens: tokens, contextWindow: window,
                           updated: updated, cache: CacheInfo(p.promptCache), cwd: dir)
    }
}
