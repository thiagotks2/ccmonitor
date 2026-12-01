import Foundation

/// Configura a status line do Claude Code para alimentar o CCMonitor (automático ao abrir o app).
enum StatusLineInstaller {
    enum State: Equatable { case ready, conflict(String), noClaudeCode, unavailable, failed(String) }
    /// combine: mantém a status line do usuário (encadeada). replace: troca pela do CCMonitor.
    enum Resolution { case combine, replace }

    static func install(resolution: Resolution? = nil) -> State {
        let fm = FileManager.default
        // Só para testes: com CCMONITOR_DEBUG=1, CCMONITOR_HOME simula outra pasta pessoal (ex.: Mac sem Claude Code).
        let env = ProcessInfo.processInfo.environment
        let home = (env["CCMONITOR_DEBUG"] == "1" ? env["CCMONITOR_HOME"].map { URL(fileURLWithPath: $0) } : nil)
            ?? fm.homeDirectoryForCurrentUser
        // O script vem embutido no .app (Contents/Resources/statusline.sh)
        // Claude Code cria ~/.claude na primeira execução; sem ela, não há onde configurar.
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: home.appendingPathComponent(".claude").path, isDirectory: &isDir), isDir.boolValue else { return .noClaudeCode }
        guard let src = Bundle.main.url(forResource: "statusline", withExtension: "sh") else { return .unavailable }
        do {
            let dir = home.appendingPathComponent(".ccmonitor")
            try fm.createDirectory(at: dir.appendingPathComponent("sessions"), withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent("statusline.sh")
            try? fm.removeItem(at: dest)
            try fm.copyItem(at: src, to: dest)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dest.path)
            for d in [dir, dir.appendingPathComponent("sessions")] {
                try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: d.path)
            }
            for f in ((try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [])
                where f.pathExtension == "json" || f.lastPathComponent == "chain-command" {
                try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: f.path)
            }
            let chain = dir.appendingPathComponent("chain-command")

            let settings = home.appendingPathComponent(".claude/settings.json")
            var dict: [String: Any] = [:]
            if let data = try? Data(contentsOf: settings) {
                guard let d = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    return .failed(L.t("settings.json inválido", "invalid settings.json"))
                }
                dict = d
            }
            var sl = dict["statusLine"] as? [String: Any]
            if let cmd = sl?["command"] as? String {
                if cmd.contains("statusline.sh") && cmd.contains(".ccmonitor") { return .ready }
                guard let resolution else { return .conflict(cmd) }
                if resolution == .combine { try cmd.write(to: chain, atomically: true, encoding: .utf8) }
                else { try? fm.removeItem(at: chain) }
            }
            // Backup com data a cada alteração (nunca sobrescreve um backup anterior)
            if fm.fileExists(atPath: settings.path) {
                let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyyMMdd-HHmmss"
                let backup = home.appendingPathComponent(".claude/settings.json.bak-ccmonitor-\(f.string(from: Date()))")
                if !fm.fileExists(atPath: backup.path) { try fm.copyItem(at: settings, to: backup) }
            }
            sl = sl ?? ["type": "command"]
            sl?["command"] = dest.path
            dict["statusLine"] = sl
            let out = try JSONSerialization.data(withJSONObject: dict, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
            try out.write(to: settings, options: .atomic)
            return .ready
        } catch { return .failed(error.localizedDescription) }
    }
}
