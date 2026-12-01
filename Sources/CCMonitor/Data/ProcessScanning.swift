import Foundation

/// Um processo do Claude Code em execução.
struct ClaudeProcess: Equatable {
    var cwd: String          // diretório de trabalho do processo
    var sessionId: String?   // se foi iniciado com --resume/--session-id <uuid>
}

/// Quem descobre os processos do Claude Code abertos (o sistema de verdade, ou um falso nos testes).
protocol ProcessScanning: Sendable {
    func scan() -> [ClaudeProcess]
}
