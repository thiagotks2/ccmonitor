import Foundation

/// Lê os transcripts do Claude Code em `~/.claude/projects/*/<id>.jsonl`: fallback para sessões
/// sem status line e origem das compactações.
struct TranscriptReader {
    var projectsDir: URL
    var config = DataSourceConfig()
    var now: () -> Date = Date.init

    struct Usage: Equatable {
        var tokens: Int
        var model: String
        var cwd: String
    }

    /// Sessões recentes que ainda não são conhecidas (`known`), com o contexto da última resposta do assistente.
    func sessions(excluding known: Set<String>) -> [SessionInfo] {
        var seen = known
        var out: [SessionInfo] = []
        for dir in FS.subdirectories(of: projectsDir) {
            for url in FS.files(in: dir, ext: "jsonl") {
                guard let mod = FS.modificationDate(url), now().timeIntervalSince(mod) < config.transcriptMaxAge else { continue }
                let sid = url.deletingPathExtension().lastPathComponent
                guard !seen.contains(sid), let usage = lastUsage(in: url) else { continue }
                seen.insert(sid)
                let project = usage.cwd.isEmpty ? Self.projectName(fromDirectory: dir.lastPathComponent)
                                                : (usage.cwd as NSString).lastPathComponent
                out.append(SessionInfo(id: sid, project: project, model: Model.pretty(usage.model), contextTokens: usage.tokens,
                                       contextWindow: window(forModel: usage.model), updated: mod, cwd: usage.cwd))
            }
        }
        return out
    }

    func transcriptURL(for sessionId: String) -> URL? {
        for dir in FS.subdirectories(of: projectsDir) {
            let url = dir.appendingPathComponent(sessionId + ".jsonl")
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    /// Janela de contexto: 1M para modelos "[1m]", senão a padrão.
    func window(forModel model: String) -> Int { model.contains("1m") ? config.largeWindow : config.defaultWindow }

    /// "-Users-foo-projetos-www-colibra" → "colibra" (aproximação, usada só sem `cwd`).
    static func projectName(fromDirectory name: String) -> String { name.split(separator: "-").last.map(String.init) ?? name }

    /// Lê o fim do transcript e devolve tokens de contexto, modelo e `cwd` da última resposta do assistente.
    func lastUsage(in url: URL) -> Usage? {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        let size = (try? h.seekToEnd()) ?? 0
        try? h.seek(toOffset: size > config.transcriptTailBytes ? size - config.transcriptTailBytes : 0)
        guard let data = try? h.readToEnd(), let text = String(data: data, encoding: .utf8) else { return nil }
        for line in text.split(separator: "\n").reversed() {
            guard line.contains("\"usage\""),
                  let d = line.data(using: .utf8),
                  let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let msg = j["message"] as? [String: Any],
                  let u = msg["usage"] as? [String: Any] else { continue }
            let tokens = ["input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"]
                .reduce(0) { $0 + (u[$1] as? Int ?? 0) }
            if tokens > 0 { return Usage(tokens: tokens, model: msg["model"] as? String ?? "", cwd: j["cwd"] as? String ?? "") }
        }
        return nil
    }
}
