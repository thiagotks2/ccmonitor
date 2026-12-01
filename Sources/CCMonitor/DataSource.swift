import Foundation

/// Lê (1) snapshots gravados pela status line em ~/.ccmonitor e
/// (2) transcripts em ~/.claude/projects como fallback para o contexto.
final class DataSource {
    private let fm = FileManager.default
    private let home = FileManager.default.homeDirectoryForCurrentUser
    var defaultWindow = 200_000

    func load() -> Snapshot {
        var snap = Snapshot()
        var byId: [String: SessionInfo] = [:]

        // 1) Snapshots da status line (fonte mais precisa)
        let dir = home.appendingPathComponent(".ccmonitor/sessions")
        var newestLimitsDate = Date.distantPast
        for url in files(in: dir, ext: "json") {
            guard let mod = modDate(url), Date().timeIntervalSince(mod) < 12 * 3600,
                  let data = try? Data(contentsOf: url),
                  let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            let sid = (j["session_id"] as? String) ?? url.deletingPathExtension().lastPathComponent
            let cw = j["context_window"] as? [String: Any] ?? [:]
            let window = (cw["context_window_size"] as? Int) ?? defaultWindow
            var tokens = 0
            if let p = num(cw["used_percentage"]) { tokens = Int(p / 100 * Double(window)) }
            let model = ((j["model"] as? [String: Any])?["display_name"] as? String) ?? ""
            let cwd = ((j["workspace"] as? [String: Any])?["current_dir"] as? String) ?? (j["cwd"] as? String) ?? ""
            byId[sid] = SessionInfo(id: sid, project: (cwd as NSString).lastPathComponent, model: Model.pretty(model),
                                    contextTokens: tokens, contextWindow: window, updated: mod, cache: cacheInfo(j["prompt_cache"]), cwd: cwd)
            if let rl = j["rate_limits"] as? [String: Any], mod > newestLimitsDate {
                newestLimitsDate = mod
                snap.fiveHour = limit(rl["five_hour"])
                snap.weekly = limit(rl["seven_day"])
            }
        }

        // 2) Transcripts (fallback / sessões sem status line configurada)
        let projects = home.appendingPathComponent(".claude/projects")
        for pdir in (try? fm.contentsOfDirectory(at: projects, includingPropertiesForKeys: nil)) ?? [] {
            for url in files(in: pdir, ext: "jsonl") {
                guard let mod = modDate(url), Date().timeIntervalSince(mod) < 6 * 3600 else { continue }
                let sid = url.deletingPathExtension().lastPathComponent
                if byId[sid] != nil { continue }
                if let (tokens, model, cwd) = lastUsage(url) {
                    let window = model.contains("[1m]") || model.contains("1m") ? 1_000_000 : defaultWindow
                    byId[sid] = SessionInfo(id: sid, project: cwd.isEmpty ? prettyProject(pdir.lastPathComponent) : (cwd as NSString).lastPathComponent,
                                            model: Model.pretty(model),
                                            contextTokens: tokens, contextWindow: window, updated: mod, cwd: cwd)
                }
            }
        }
        snap.sessions = byId.values.sorted { $0.updated > $1.updated }
        markLive(&snap.sessions)
        if let i = snap.sessions.firstIndex(where: { $0.live }) { snap.sessions[i].compaction = compaction(sid: snap.sessions[i].id) }
        return snap
    }

    /// Marca como `live` as sessões que têm um Claude Code aberto: cada processo `claude` cobre uma sessão do mesmo
    /// diretório (a mais recente); se foi iniciado com `--resume <id>`, cobre exatamente essa. Sem processo → nenhuma.
    private func markLive(_ sessions: inout [SessionInfo]) {
        var quota: [String: Int] = [:]   // diretório → nº de processos abertos nele
        var resumed: [String] = []
        for p in LiveClaude.scan() {
            quota[LiveClaude.normalized(p.cwd), default: 0] += 1
            if let id = p.sessionId { resumed.append(id) }
        }
        guard !quota.isEmpty else { return }
        for id in resumed {
            guard let i = sessions.firstIndex(where: { $0.id == id }), !sessions[i].live else { continue }
            sessions[i].live = true
            let key = LiveClaude.normalized(sessions[i].cwd)
            if let q = quota[key], q > 0 { quota[key] = q - 1 }
        }
        for i in sessions.indices where !sessions[i].live && !sessions[i].cwd.isEmpty {
            let key = LiveClaude.normalized(sessions[i].cwd)
            if let q = quota[key], q > 0 { sessions[i].live = true; quota[key] = q - 1 }
        }
    }

    // MARK: helpers
    private func files(in dir: URL, ext: String) -> [URL] {
        ((try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == ext }
    }
    private func modDate(_ url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }
    private func num(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue }
    private func cacheInfo(_ v: Any?) -> CacheInfo? {
        guard let d = v as? [String: Any], let exp = num(d["expires_at"]) else { return nil }
        let ttlStr = (d["ttl"] as? String) ?? "5m"
        let n = Double(ttlStr.dropLast()) ?? 5
        let ttl = ttlStr.hasSuffix("h") ? n * 3600 : ttlStr.hasSuffix("s") ? n : n * 60
        return CacheInfo(expiresAt: Date(timeIntervalSince1970: exp > 1e12 ? exp / 1000 : exp), ttl: ttl,
                         recacheTokens: (d["recache_tokens_if_cold"] as? NSNumber)?.intValue,
                         hitRatio: num(d["hit_ratio"]), misses: (d["misses"] as? NSNumber)?.intValue ?? 0,
                         lastMissCause: d["last_miss_cause"] as? String, requests: (d["requests"] as? NSNumber)?.intValue)
    }

    // MARK: compactações (varredura incremental do transcript)
    private struct ScanState { var offset: UInt64 = 0; var result = Compaction() }
    private var scans: [String: ScanState] = [:]
    private let lock = NSLock()
    private static let iso: [ISO8601DateFormatter] = {
        let a = ISO8601DateFormatter(); a.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return [a, ISO8601DateFormatter()]
    }()

    private func transcriptURL(_ sid: String) -> URL? {
        let projects = home.appendingPathComponent(".claude/projects")
        for d in (try? fm.contentsOfDirectory(at: projects, includingPropertiesForKeys: nil)) ?? [] {
            let u = d.appendingPathComponent(sid + ".jsonl")
            if fm.fileExists(atPath: u.path) { return u }
        }
        return nil
    }

    /// Lê só os bytes novos desde a última varredura; guarda contagem e a última compactação.
    private func compaction(sid: String) -> Compaction? {
        guard let url = transcriptURL(sid), let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        lock.lock(); defer { lock.unlock() }
        var st = scans[url.path] ?? ScanState()
        let size = (try? h.seekToEnd()) ?? 0
        if size < st.offset { st = ScanState() }
        try? h.seek(toOffset: st.offset)
        let needle = Data("compact_boundary".utf8)
        var carry = Data(), pos = st.offset
        while pos < size, let chunk = try? h.read(upToCount: 8_000_000), !chunk.isEmpty {
            pos += UInt64(chunk.count)
            var buf = carry + chunk
            guard let nl = buf.lastIndex(of: 10) else { carry = buf; continue }
            carry = Data(buf[buf.index(after: nl)...])
            buf = Data(buf[...nl])
            for line in buf.split(separator: 10) where line.range(of: needle) != nil {
                guard let j = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any],
                      j["subtype"] as? String == "compact_boundary" else { continue }
                let m = j["compactMetadata"] as? [String: Any] ?? [:]
                st.result.count += 1
                st.result.trigger = m["trigger"] as? String
                st.result.pre = (m["preTokens"] as? NSNumber)?.intValue
                st.result.post = (m["postTokens"] as? NSNumber)?.intValue
                if let ts = j["timestamp"] as? String { st.result.lastAt = Self.iso.lazy.compactMap { $0.date(from: ts) }.first }
            }
        }
        st.offset = pos - UInt64(carry.count)
        scans[url.path] = st
        return st.result
    }

    private func limit(_ v: Any?) -> Limit? {
        guard let d = v as? [String: Any], let p = num(d["used_percentage"]) else { return nil }
        var date: Date?
        if let t = num(d["resets_at"]) { date = Date(timeIntervalSince1970: t > 1e12 ? t / 1000 : t) }
        else if let s = d["resets_at"] as? String { date = ISO8601DateFormatter().date(from: s) }
        return Limit(percent: p, resetsAt: date)
    }
    private func prettyProject(_ dirName: String) -> String {
        // "-Users-foo-projetos-www-colibra" -> "colibra" (aproximação)
        dirName.split(separator: "-").last.map(String.init) ?? dirName
    }

    /// Lê o final do transcript e devolve (tokens de contexto, modelo) da última resposta do assistente.
    private func lastUsage(_ url: URL) -> (Int, String, String)? {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        let size = (try? h.seekToEnd()) ?? 0
        let chunk: UInt64 = 400_000
        try? h.seek(toOffset: size > chunk ? size - chunk : 0)
        guard let data = try? h.readToEnd(), let text = String(data: data, encoding: .utf8) else { return nil }
        for line in text.split(separator: "\n").reversed() {
            guard line.contains("\"usage\""),
                  let d = line.data(using: .utf8),
                  let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let msg = j["message"] as? [String: Any],
                  let u = msg["usage"] as? [String: Any] else { continue }
            let t = (u["input_tokens"] as? Int ?? 0) + (u["cache_creation_input_tokens"] as? Int ?? 0)
                  + (u["cache_read_input_tokens"] as? Int ?? 0)
            if t > 0 { return (t, msg["model"] as? String ?? "", j["cwd"] as? String ?? "") }
        }
        return nil
    }
}
