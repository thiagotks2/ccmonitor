import AppKit

/// Mesmo bichinho do ícone do app, desenhado vetorialmente para a barra de menu.
enum Mascot {
    static let grid = [
        "..XXXXXXXXX..", "..XXXXXXXXX..", "..XXXXXXXXX..",
        "XXXXXXXXXXXXX", "XXXXXXXXXXXXX",
        "..XXXXXXXXX..", "..XXXXXXXXX..",
        "..X.X...X.X..", "..X.X...X.X..",
    ]
    static let eyes: [(Int, Int)] = [(4, 1), (4, 2), (8, 1), (8, 2)]
    static let terracotta = NSColor(red: 0.85, green: 0.47, blue: 0.34, alpha: 1)

    /// Imagem da barra de menu: o bichinho, com a cor do corpo opcionalmente definida pela temperatura do cache.
    static func menuBarImage(body: NSColor? = nil) -> NSImage {
        let cell: CGFloat = 1.5
        let w = cell * 13, h = cell * 9
        let total = NSSize(width: w, height: 18)
        let img = NSImage(size: total, flipped: false) { _ in
            let oy = (total.height - h) / 2
            (body ?? terracotta).setFill()
            for (r, row) in grid.enumerated() {
                for (c, ch) in row.enumerated() where ch == "X" {
                    NSRect(x: CGFloat(c) * cell, y: oy + CGFloat(8 - r) * cell, width: cell, height: cell).fill()
                }
            }
            NSColor(white: 0.1, alpha: 0.9).setFill()
            for (c, r) in eyes {
                NSRect(x: CGFloat(c) * cell, y: oy + CGFloat(8 - r) * cell, width: cell, height: cell).fill()
            }
            return true
        }
        img.isTemplate = false
        return img
    }
}
