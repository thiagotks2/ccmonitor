import Foundation

struct SessionInfo: Identifiable, Equatable {
    var id: String
    var project: String
    var model: String
    var contextTokens: Int
    var contextWindow: Int
    var updated: Date
    var cache: CacheInfo? = nil
    var compaction: Compaction? = nil
    var cwd: String = ""      // diretório do projeto (para casar com o processo `claude`)
    var live = false          // há um processo do Claude Code aberto nessa sessão agora
    var contextPercent: Double { min(100, Double(contextTokens) / Double(max(contextWindow, 1)) * 100) }
}
