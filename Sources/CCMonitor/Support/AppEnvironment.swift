import Foundation

/// Variáveis de ambiente que mudam o comportamento do app (CCMONITOR_DEMO / DEBUG / HOME), lidas num só lugar.
struct AppEnvironment {
    /// Dados fictícios, sem polling e sem gravar preferências (imagens do README).
    var isDemo: Bool
    /// Ganchos de teste (`notifyutil`) e `CCMONITOR_HOME`.
    var isDebug: Bool
    var paths: AppPaths

    init(variables: [String: String] = ProcessInfo.processInfo.environment,
         realHome: URL = FileManager.default.homeDirectoryForCurrentUser) {
        isDemo = variables["CCMONITOR_DEMO"] == "1"
        isDebug = variables["CCMONITOR_DEBUG"] == "1"
        // CCMONITOR_HOME só vale em modo debug (simula outra pasta pessoal, ex.: Mac sem Claude Code).
        let override = isDebug ? variables["CCMONITOR_HOME"].map { URL(fileURLWithPath: $0) } : nil
        paths = AppPaths(home: override ?? realHome)
    }

    var debugHooksEnabled: Bool { isDebug || isDemo }
}
