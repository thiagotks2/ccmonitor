import Foundation

/// Limites e tamanhos usados na leitura dos dados (nomeados, em vez de números soltos pelo código).
struct DataSourceConfig {
    /// Snapshots da status line mais velhos que isto são ignorados.
    var sessionMaxAge: TimeInterval = 12 * 3600
    /// Transcripts mais velhos que isto não entram no fallback.
    var transcriptMaxAge: TimeInterval = 6 * 3600
    /// Quanto tempo uma sessão que estava viva continua viva após um scan que não a encontrou (falhas transitórias).
    var liveGrace: TimeInterval = 30
    /// Janela de contexto assumida quando a status line não informa.
    var defaultWindow = 200_000
    /// Janela dos modelos com contexto de 1M tokens.
    var largeWindow = 1_000_000
    /// Quantos bytes do fim do transcript são lidos para achar o último `usage`.
    var transcriptTailBytes: UInt64 = 400_000
    /// Tamanho do bloco lido por vez na varredura de compactações.
    var compactionChunkBytes = 8_000_000
}
