import Foundation

/// Textos dos limites de 5 horas e semanal.
enum LimitText {
    /// "em 2h 10min" / "em 3d 4h" / "Renovando…" (já passou do horário). Vazio sem horário de renovação.
    static func resetText(_ limit: Limit?, now: Date = Date()) -> String {
        guard let date = limit?.resetsAt else { return "" }
        let seconds = Int(date.timeIntervalSince(now))
        if seconds <= 0 { return L.t("Renovando…", "Renewing…") }
        let h = seconds / 3600, m = (seconds % 3600) / 60
        let prefix = L.t("em", "in")
        return h >= 24 ? "\(prefix) \(h / 24)d \(h % 24)h" : "\(prefix) \(h)h \(m)min"
    }

    /// "Renova quarta-feira 14:00 · em 20h 32min" (semanal) / "Renova 20:12 · em 1h 52min" (5h; com o dia se não for hoje).
    static func detail(_ limit: Limit?, weekly: Bool, now: Date = Date()) -> String {
        guard let date = limit?.resetsAt else { return "" }
        let relative = resetText(limit, now: now)
        if date.timeIntervalSince(now) <= 0 { return relative }
        let clock = DateText.clock(date, alwaysWithDay: weekly, longDay: true, now: now)
        return L.t("Renova ", "Resets ") + clock + " · " + relative
    }
}
