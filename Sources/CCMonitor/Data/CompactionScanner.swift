import Foundation

/// Conta as compactações de um transcript lendo só os bytes novos desde a última varredura.
final class CompactionScanner: @unchecked Sendable {
    private struct State { var offset: UInt64 = 0; var result = Compaction() }
    private var states: [String: State] = [:]
    private let lock = NSLock()
    private let chunkBytes: Int

    init(chunkBytes: Int = DataSourceConfig().compactionChunkBytes) { self.chunkBytes = chunkBytes }

    /// `nil` se o arquivo não puder ser aberto.
    func scan(_ url: URL) -> Compaction? {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        lock.lock(); defer { lock.unlock() }
        var state = states[url.path] ?? State()
        let size = (try? h.seekToEnd()) ?? 0
        if size < state.offset { state = State() }   // arquivo recomeçou: varre de novo
        try? h.seek(toOffset: state.offset)
        var carry = Data(), pos = state.offset
        while pos < size, let chunk = try? h.read(upToCount: chunkBytes), !chunk.isEmpty {
            pos += UInt64(chunk.count)
            let buf = carry + chunk
            guard let lastNewline = buf.lastIndex(of: 10) else { carry = buf; continue }
            carry = Data(buf[buf.index(after: lastNewline)...])   // linha incompleta: fica para o próximo bloco
            Self.apply(lines: Data(buf[...lastNewline]), to: &state.result)
        }
        state.offset = pos - UInt64(carry.count)
        states[url.path] = state
        return state.result
    }

    private static let needle = Data("compact_boundary".utf8)

    private static func apply(lines: Data, to result: inout Compaction) {
        for line in lines.split(separator: 10) where line.range(of: needle) != nil {
            guard let j = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any],
                  j["subtype"] as? String == "compact_boundary" else { continue }
            let meta = j["compactMetadata"] as? [String: Any] ?? [:]
            result.count += 1
            result.trigger = meta["trigger"] as? String
            result.pre = (meta["preTokens"] as? NSNumber)?.intValue
            result.post = (meta["postTokens"] as? NSNumber)?.intValue
            if let ts = j["timestamp"] as? String { result.lastAt = ISODate.parse(ts) }
        }
    }
}
