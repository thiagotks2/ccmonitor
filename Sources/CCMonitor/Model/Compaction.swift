import Foundation

/// Histórico de compactações da conversa (lido dos registros `compact_boundary` do transcript).
struct Compaction: Equatable {
    var count = 0
    var lastAt: Date?
    var trigger: String?
    var pre: Int?
    var post: Int?
}
