import Foundation

/// Texto ao lado do ícone na barra de menu, na ordem: cache, contexto, 5h, semanal.
/// Com mais de um item mostra rótulos ("Cache:", "5h:"…); com um só, apenas o valor.
enum MenuBarLabel {
    static func text(_ snapshot: Snapshot, _ prefs: MenuBarPreferences, now: Date = Date()) -> String {
        var items: [(label: String, value: String)] = []
        if prefs.showCache, let cache = snapshot.active?.cache {
            items.append(("Cache", cache.isWarm(at: now) ? Dur.compact(cache.remaining(at: now)) : L.t("frio", "cold")))
        }
        if prefs.showContext, let session = snapshot.active { items.append(("Ctx", "\(Int(session.contextPercent))%")) }
        if prefs.showFiveHour, let value = limit(snapshot.fiveHour, now: now) { items.append(("5h", value)) }
        if prefs.showWeekly, let value = limit(snapshot.weekly, now: now) { items.append(("7d", value)) }
        if items.count == 1 { return items[0].value }
        return items.map { "\($0.label): \($0.value)" }.joined(separator: "  ·  ")
    }

    /// "38% ↻2h10" (percentual usado e tempo até renovar).
    private static func limit(_ l: Limit?, now: Date) -> String? {
        guard let l else { return nil }
        let reset = l.resetsAt.map { " ↻" + Dur.compact($0.timeIntervalSince(now)) } ?? ""
        return "\(Int(l.percent))%" + reset
    }
}
