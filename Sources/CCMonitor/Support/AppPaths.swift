import Foundation

/// Todos os caminhos do app, derivados de uma única pasta pessoal (injetável nos testes).
struct AppPaths: Equatable {
    var home: URL

    init(home: URL = FileManager.default.homeDirectoryForCurrentUser) { self.home = home }

    var claudeDir: URL { home.appendingPathComponent(".claude") }
    var projectsDir: URL { claudeDir.appendingPathComponent("projects") }
    var settingsFile: URL { claudeDir.appendingPathComponent("settings.json") }

    var ccmonitorDir: URL { home.appendingPathComponent(".ccmonitor") }
    var sessionsDir: URL { ccmonitorDir.appendingPathComponent("sessions") }
    var statuslineScript: URL { ccmonitorDir.appendingPathComponent("statusline.sh") }
    var chainCommand: URL { ccmonitorDir.appendingPathComponent("chain-command") }
    var demoFrameFile: URL { ccmonitorDir.appendingPathComponent("demo-frame.txt") }
    var debugClickFile: URL { ccmonitorDir.appendingPathComponent("debug-click") }
}
