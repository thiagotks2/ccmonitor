import Foundation

/// Fonte do `Snapshot` que o app mostra (dados reais em `DataSource`, fictícios em `DemoSnapshotProvider`).
protocol SnapshotProviding: Sendable {
    func load() -> Snapshot
}

/// Dados fictícios (CCMONITOR_DEMO=1).
struct DemoSnapshotProvider: SnapshotProviding {
    func load() -> Snapshot { .demo() }
}
