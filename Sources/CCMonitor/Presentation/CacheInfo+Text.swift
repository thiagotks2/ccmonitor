import Foundation

/// Textos de exibição do cache (localizados). A lógica de tempo está em `Model/CacheInfo.swift`.
extension CacheInfo {
    func label(at now: Date = Date()) -> String {
        if !isWarm(at: now) { return L.t("frio", "cold") }
        return fraction(at: now) <= Self.coolingFraction ? L.t("esfriando", "cooling") : L.t("quente", "warm")
    }
    var label: String { label() }
    var ttlText: String { Dur.readable(ttl) }

    /// Texto curto para listas: "quente · 47min" / "frio há 15min".
    func shortText(at now: Date = Date()) -> String {
        let r = remaining(at: now)
        return isWarm(at: now) ? "\(label(at: now)) · \(Dur.readable(r))"
                               : L.t("frio há \(Dur.readable(-r))", "cold \(Dur.readable(-r)) ago")
    }
    var shortText: String { shortText() }

    private var clock: String {
        let f = DateFormatter()
        f.locale = Locale.current
        f.setLocalizedDateFormatFromTemplate(Calendar.current.isDateInToday(expiresAt) ? "jmm" : "EEEjmm")
        return f.string(from: expiresAt)
    }
    func expiryLine(at now: Date = Date()) -> String {
        let r = remaining(at: now)
        return isWarm(at: now) ? L.t("Esfria às \(clock) · em \(Dur.readable(r))", "Cools at \(clock) · in \(Dur.readable(r))")
                               : L.t("Esfriou às \(clock) · há \(Dur.readable(-r))", "Went cold at \(clock) · \(Dur.readable(-r)) ago")
    }
    var expiryLine: String { expiryLine() }

    var costLine: String? {
        recacheTokens.map { L.t("Se esfriar, a próxima mensagem reprocessa ~\($0 / 1000)k tokens.", "If cold, the next message reprocesses ~\($0 / 1000)k tokens.") }
    }
    var statsLine: String? {
        var parts: [String] = []
        if let h = hitRatio { parts.append(L.t("Aproveitamento \(Int((h * 100).rounded()))%", "Hit rate \(Int((h * 100).rounded()))%")) }
        if misses > 0 {
            parts.append(L.t("\(misses) perda(s)", "\(misses) miss(es)") + (lastMissCause.map { " · " + $0 } ?? ""))
        } else if requests != nil {
            parts.append(L.t("nenhuma perda", "no misses"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
