import AppKit

/// Mesmo bichinho do ícone do app, desenhado vetorialmente para a barra de menu.
enum Mascot {
    /// Monitor de blocos: X = moldura/suporte, d = tela escura, E = olhos (acesos na tela).
    static let grid = [
    ".XXXXXXXXXXX.",
    ".XdddddddddX.",
    ".XddEdddEddX.",
    ".XddEdddEddX.",
    ".XdddddddddX.",
    ".XXXXXXXXXXX.",
    ".....XXX.....",
    "..XXXXXXXXX..",
]
    static let terracotta = NSColor(red: 0.85, green: 0.47, blue: 0.34, alpha: 1)

    /// Imagem da barra de menu: o monitor; moldura, suporte e olhos na cor do corpo (temperatura do cache), tela escura.
    static func menuBarImage(body: NSColor? = nil) -> NSImage {
        let cell: CGFloat = 1.6
        let rows = grid.count
        let w = cell * 13, h = cell * CGFloat(rows)
        let total = NSSize(width: w, height: 18)
        let img = NSImage(size: total, flipped: false) { _ in
            let oy = (total.height - h) / 2
            let color = body ?? terracotta
            for (r, row) in grid.enumerated() {
                for (c, ch) in row.enumerated() where ch != "." {
                    (ch == "d" ? NSColor(white: 0.1, alpha: 0.92) : color).setFill()
                    NSRect(x: CGFloat(c) * cell, y: oy + CGFloat(rows - 1 - r) * cell, width: cell, height: cell).fill()
                }
            }
            return true
        }
        img.isTemplate = false
        return img
    }
}
