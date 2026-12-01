import Foundation

/// Quem configura a status line do Claude Code (o instalador real, ou um falso nos testes).
protocol StatusLineInstalling {
    func install(resolution: StatusLineInstaller.Resolution?) -> StatusLineInstaller.State
}

/// Configura a status line do Claude Code para alimentar o CCMonitor (automático ao abrir o app).
struct StatusLineInstaller: StatusLineInstalling {
    enum State: Equatable {
        case ready, conflict(String), noClaudeCode, unavailable, failed(String)
        var isConflict: Bool { if case .conflict = self { return true }; return false }
    }
    /// combine: mantém a status line do usuário (encadeada). replace: troca pela do CCMonitor.
    enum Resolution { case combine, replace }
    private enum InstallError: Error { case invalidSettings }

    var paths: AppPaths
    /// O script vem embutido no .app (Contents/Resources/statusline.sh); `nil` fora do .app.
    var scriptSource: URL?
    var now: () -> Date = Date.init

    init(paths: AppPaths, scriptSource: URL? = Bundle.main.url(forResource: "statusline", withExtension: "sh"),
         now: @escaping () -> Date = Date.init) {
        self.paths = paths
        self.scriptSource = scriptSource
        self.now = now
    }

    func install(resolution: Resolution? = nil) -> State {
        // Claude Code cria ~/.claude na primeira execução; sem ela, não há onde configurar.
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: paths.claudeDir.path, isDirectory: &isDir), isDir.boolValue else { return .noClaudeCode }
        guard let source = scriptSource else { return .unavailable }
        do {
            try installScript(from: source)
            var settings = try loadSettings()
            var statusLine = settings["statusLine"] as? [String: Any]
            if let command = statusLine?["command"] as? String {
                if Self.isOurs(command) { return .ready }
                guard let resolution else { return .conflict(command) }
                try apply(resolution, replacing: command)
            }
            try backupSettings()
            statusLine = statusLine ?? ["type": "command"]
            statusLine?["command"] = paths.statuslineScript.path
            settings["statusLine"] = statusLine
            try save(settings)
            return .ready
        } catch InstallError.invalidSettings {
            return .failed(L.t("settings.json inválido", "invalid settings.json"))
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    static func isOurs(_ command: String) -> Bool { command.contains("statusline.sh") && command.contains(".ccmonitor") }

    // MARK: passos

    /// Copia o script para ~/.ccmonitor e deixa tudo só do usuário (700 nas pastas, 600 nos dados).
    private func installScript(from source: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: paths.sessionsDir, withIntermediateDirectories: true)
        try? fm.removeItem(at: paths.statuslineScript)
        try fm.copyItem(at: source, to: paths.statuslineScript)
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: paths.statuslineScript.path)
        for dir in [paths.ccmonitorDir, paths.sessionsDir] {
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path)
        }
        for file in FS.subdirectories(of: paths.ccmonitorDir)
            where file.pathExtension == "json" || file.lastPathComponent == paths.chainCommand.lastPathComponent {
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        }
    }

    private func loadSettings() throws -> [String: Any] {
        guard let data = try? Data(contentsOf: paths.settingsFile) else { return [:] }
        guard let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw InstallError.invalidSettings }
        return dict
    }

    private func apply(_ resolution: Resolution, replacing command: String) throws {
        switch resolution {
        case .combine: try command.write(to: paths.chainCommand, atomically: true, encoding: .utf8)
        case .replace: try? FileManager.default.removeItem(at: paths.chainCommand)
        }
    }

    /// Backup com data a cada alteração (nunca sobrescreve um backup anterior).
    private func backupSettings() throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: paths.settingsFile.path) else { return }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmmss"
        let backup = paths.claudeDir.appendingPathComponent("settings.json.bak-ccmonitor-\(f.string(from: now()))")
        if !fm.fileExists(atPath: backup.path) { try fm.copyItem(at: paths.settingsFile, to: backup) }
    }

    private func save(_ settings: [String: Any]) throws {
        let data = try JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        try data.write(to: paths.settingsFile, options: .atomic)
    }
}
