import Foundation

/// Configura a status line do Claude Code para alimentar o CCMonitor (automático ao abrir o app).
enum StatusLineInstaller {
    enum State: Equatable { case ready, conflict(String), unavailable, failed(String) }
    /// combine: mantém a status line do usuário (encadeada). replace: troca pela do CCMonitor.
    enum Resolution { case combine, replace }

    static func install(resolution: Resolution? = nil) -> State {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        // O script vem embutido no .app (Contents/Resources/statusline.sh)
        guard let src = Bundle.main.url(forResource: "statusline", withExtension: "sh") else { return .unavailable }
        do {
            let dir = home.appendingPathComponent(".ccmonitor")
            try fm.createDirectory(at: dir.appendingPathComponent("sessions"), withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent("statusline.sh")
            try? fm.removeItem(at: dest)
            try fm.copyItem(at: src, to: dest)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dest.path)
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
            let backup = home.appendingPathComponent(".claude/settings.json.bak-ccmonitor")
            if fm.fileExists(atPath: settings.path), !fm.fileExists(atPath: backup.path) { try fm.copyItem(at: settings, to: backup) }
            sl = sl ?? ["type": "command"]
            sl?["command"] = dest.path
            dict["statusLine"] = sl
            let out = try JSONSerialization.data(withJSONObject: dict, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
            try out.write(to: settings, options: .atomic)
            return .ready
        } catch { return .failed(error.localizedDescription) }
    }
}
