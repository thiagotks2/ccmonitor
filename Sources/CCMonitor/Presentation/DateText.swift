import Foundation

enum DateText {
    /// Hora local ("14:00"); com o dia da semana antes se não for hoje (ou sempre, com `alwaysWithDay`).
    static func clock(_ date: Date, alwaysWithDay: Bool = false, longDay: Bool = false, now: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale.current
        let withDay = alwaysWithDay || !Calendar.current.isDate(date, inSameDayAs: now)
        f.setLocalizedDateFormatFromTemplate((withDay ? (longDay ? "EEEE" : "EEE") : "") + "jmm")
        return f.string(from: date)
    }
}
