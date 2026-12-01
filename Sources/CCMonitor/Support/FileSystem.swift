import Foundation

/// Pequenos utilitários de disco usados pelos leitores de dados.
enum FS {
    static func files(in dir: URL, ext: String) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == ext }
    }

    static func subdirectories(of dir: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
    }

    static func modificationDate(_ url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    /// Caminho comparável (resolve links simbólicos, ex.: /var → /private/var).
    static func normalized(_ path: String) -> String {
        guard !path.isEmpty else { return "" }
        return URL(fileURLWithPath: path).resolvingSymlinksInPath().path
    }
}

/// Datas ISO-8601 dos transcripts/JSONs, com ou sem frações de segundo.
enum ISODate {
    private static let formatters: [ISO8601DateFormatter] = {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return [fractional, ISO8601DateFormatter()]
    }()

    static func parse(_ text: String) -> Date? { formatters.lazy.compactMap { $0.date(from: text) }.first }
}
