import Foundation

enum CompactionText {
    /// "Compactada 2× · última 14:00 (automática) · 368k → 46k".
    static func text(_ c: Compaction, now: Date = Date()) -> String {
        if c.count == 0 { return L.t("Ainda não compactada", "Not compacted yet") }
        var t = L.t("Compactada \(c.count)×", "Compacted \(c.count)×")
        if let d = c.lastAt {
            let clock = DateText.clock(d, now: now)
            t += L.t(" · última \(clock)", " · last \(clock)")
        }
        if let k = c.trigger { t += " (" + (k == "auto" ? L.t("automática", "auto") : L.t("manual", "manual")) + ")" }
        if let a = c.pre, let b = c.post { t += " · \(a / 1000)k → \(b / 1000)k" }
        return t
    }
}
