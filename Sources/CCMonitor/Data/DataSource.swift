import Foundation

/// Compõe as fontes de dados num `Snapshot`: status line (preferida) + transcripts (fallback),
/// depois marca as sessões abertas e anexa as compactações da sessão ativa.
final class DataSource: SnapshotProviding, @unchecked Sendable {
    private let statusLines: StatusLineReader
    private let transcripts: TranscriptReader
    private let compactions: CompactionScanner
    private let marker: LiveSessionMarker
    private let liveGrace: LiveGrace

    init(paths: AppPaths = AppPaths(), config: DataSourceConfig = DataSourceConfig(),
         scanner: ProcessScanning = SystemProcessScanner(), now: @escaping () -> Date = Date.init) {
        statusLines = StatusLineReader(sessionsDir: paths.sessionsDir, config: config, now: now)
        transcripts = TranscriptReader(projectsDir: paths.projectsDir, config: config, now: now)
        compactions = CompactionScanner(chunkBytes: config.compactionChunkBytes)
        marker = LiveSessionMarker(scanner: scanner)
        liveGrace = LiveGrace(grace: config.liveGrace, now: now)
    }

    func load() -> Snapshot {
        let fromStatusLine = statusLines.read()
        var byId = Dictionary(fromStatusLine.sessions.map { ($0.id, $0) }, uniquingKeysWith: { _, newer in newer })
        for s in transcripts.sessions(excluding: Set(byId.keys)) { byId[s.id] = s }

        var snapshot = Snapshot(fiveHour: fromStatusLine.fiveHour, weekly: fromStatusLine.weekly)
        snapshot.sessions = liveGrace.apply(marker.mark(byId.values.sorted { $0.updated > $1.updated }))
        if let i = snapshot.sessions.firstIndex(where: { $0.live }) {
            snapshot.sessions[i].compaction = transcripts.transcriptURL(for: snapshot.sessions[i].id).flatMap(compactions.scan)
        }
        return snapshot
    }
}
