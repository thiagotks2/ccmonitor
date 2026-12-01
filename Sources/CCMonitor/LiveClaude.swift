import Darwin
import Foundation

/// Descobre quais sessões do Claude Code estão abertas agora, olhando os processos do usuário (sem rede,
/// sem spawnar nada): um processo `claude` (ou `node` rodando o claude-code) com o diretório do projeto como `cwd`.
/// Os arquivos da status line não dizem quando a sessão foi encerrada (`exit`), por isso isto é necessário.
enum LiveClaude {
    struct Proc {
        var cwd: String          // diretório de trabalho do processo
        var sessionId: String?   // se foi iniciado com --resume/--session-id <uuid>
    }

    static func scan() -> [Proc] {
        let n = proc_listallpids(nil, 0)
        guard n > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(n) + 32)
        let got = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard got > 0 else { return [] }

        var out: [Proc] = []
        for pid in pids.prefix(Int(got)) where pid > 0 {
            // O nome do processo do binário nativo é a versão ("2.1.334"); o que identifica é o caminho/argv[0].
            // Pré-filtro barato para não ler os argumentos de todos os processos a cada ciclo.
            var pathBuf = [CChar](repeating: 0, count: 4096)
            guard proc_pidpath(pid, &pathBuf, UInt32(pathBuf.count)) > 0 else { continue }
            let path = String(cString: pathBuf)
            let base = (path as NSString).lastPathComponent
            guard base == "node" || path.localizedCaseInsensitiveContains("claude") else { continue }
            guard let parsed = procArgs(of: pid), isClaudeSession(execPath: parsed.exec, args: parsed.args),
                  let cwd = cwd(of: pid) else { continue }
            out.append(Proc(cwd: cwd, sessionId: sessionId(in: parsed.args)))
        }
        return out
    }

    /// `claude` interativo/headless; ignora os auxiliares (`--chrome-native-host`, `claude mcp …`).
    private static func isClaudeSession(execPath: String, args: [String]) -> Bool {
        if args.contains("--chrome-native-host") || args.dropFirst().first == "mcp" { return false }
        let argv0 = ((args.first ?? "") as NSString).lastPathComponent
        if argv0 == "claude" || (execPath as NSString).lastPathComponent == "claude" { return true }
        // instalação via npm: node …/claude-code/cli.js
        return args.dropFirst().prefix(2).contains { $0.contains("claude-code") }
    }

    private static func sessionId(in args: [String]) -> String? {
        let flags: Set<String> = ["--resume", "-r", "--session-id"]
        for (i, a) in args.enumerated() {
            if flags.contains(a), i + 1 < args.count, looksLikeUUID(args[i + 1]) { return args[i + 1] }
            if a.hasPrefix("--resume="), looksLikeUUID(String(a.dropFirst(9))) { return String(a.dropFirst(9)) }
        }
        return nil
    }
    private static func looksLikeUUID(_ s: String) -> Bool { s.count == 36 && UUID(uuidString: s) != nil }

    private static func cwd(of pid: pid_t) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let path = withUnsafeBytes(of: &info.pvi_cdir.vip_path) { raw in
            String(cString: raw.bindMemory(to: CChar.self).baseAddress!)
        }
        return path.isEmpty ? nil : path
    }

    /// Caminho do executável e argv do processo (KERN_PROCARGS2).
    private static func procArgs(of pid: pid_t) -> (exec: String, args: [String])? {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 4 else { return nil }
        var buf = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buf, &size, nil, 0) == 0, size > 4 else { return nil }
        let argc = Int(buf.withUnsafeBytes { $0.load(as: Int32.self) })
        var i = 4
        let execStart = i
        while i < size, buf[i] != 0 { i += 1 }   // caminho do executável
        let exec = String(decoding: buf[execStart..<i], as: UTF8.self)
        while i < size, buf[i] == 0 { i += 1 }   // preenchimento
        var out: [String] = []
        while i < size, out.count < argc {
            var j = i
            while j < size, buf[j] != 0 { j += 1 }
            out.append(String(decoding: buf[i..<j], as: UTF8.self))
            i = j + 1
        }
        return (exec, out)
    }

    /// Caminho comparável (resolve links simbólicos, ex.: /var → /private/var).
    static func normalized(_ path: String) -> String {
        guard !path.isEmpty else { return "" }
        return URL(fileURLWithPath: path).resolvingSymlinksInPath().path
    }
}
