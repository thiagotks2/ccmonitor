// Gera docs/images/menubar.png: ilustração do ícone da barra de menu em cada temperatura de cache.
// Uso: swift scripts/make-menubar-strip.swift
import AppKit

let grid = [
    ".XXXXXXXXXXX.",
    ".XdddddddddX.",
    ".XddEdddEddX.",
    ".XddEdddEddX.",
    ".XdddddddddX.",
    ".XXXXXXXXXXX.",
    ".....XXX.....",
    "..XXXXXXXXX..",
]

func drawMascot(ox: Double, oy: Double, cell: Double, color: NSColor) {
    for (r, row) in grid.enumerated() { for (col, ch) in row.enumerated() where ch != "." {
        (ch == "d" ? NSColor(white: 0.1, alpha: 0.92) : color).setFill()
        NSRect(x: ox + Double(col) * cell, y: oy + Double(grid.count - 1 - r) * cell, width: cell, height: cell).fill() } }
}

func heat(_ p: Double) -> NSColor {  // mesma escala do app (Views.swift: heatColor)
    let stops: [(Double, Double)] = [(0, 0.60), (40, 0.52), (65, 0.15), (85, 0.07), (100, 0.0)]
    let x = min(max(p, 0), 100)
    var hue = 0.0
    for k in 1..<stops.count where x <= stops[k].0 {
        let (p0, h0) = stops[k - 1], (p1, h1) = stops[k]
        hue = h0 + (h1 - h0) * (x - p0) / (p1 - p0); break
    }
    return NSColor(hue: hue, saturation: 0.78, brightness: 0.95, alpha: 1)
}

let cells: [(String, Double, String)] = [("just renewed", 85, "59m"), ("mid-window", 50, "30m"), ("cooling", 15, "9m"), ("cold", 0, "cold")]
let W = 800.0, H = 215.0, scale = 2.0
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W * scale), pixelsHigh: Int(H * scale), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)

let bg = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: W, height: H), xRadius: 18, yRadius: 18)
bg.addClip()
NSGradient(colors: [NSColor(red: 0.20, green: 0.13, blue: 0.52, alpha: 1), NSColor(red: 0.10, green: 0.32, blue: 0.78, alpha: 1),
                    NSColor(red: 0.62, green: 0.26, blue: 0.58, alpha: 1)])!.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -20)

let cw = W / Double(cells.count)
for (i, c) in cells.enumerated() {
    let cx = cw * Double(i) + cw / 2
    // "barra de menu"
    let pillW = 96.0, pillH = 30.0
    let pill = NSRect(x: cx - pillW / 2, y: 150, width: pillW, height: pillH)
    NSColor(white: 1, alpha: 0.16).setFill()
    NSBezierPath(roundedRect: pill, xRadius: 9, yRadius: 9).fill()
    // bichinho
    let cell = 1.8, mw = cell * 13, mh = cell * 8
    let ox = pill.minX + 12, oy = pill.midY - mh / 2
    drawMascot(ox: ox, oy: oy, cell: cell, color: heat(c.1))
    // texto da barra
    let t = NSAttributedString(string: c.2, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular), .foregroundColor: NSColor.white])
    t.draw(at: NSPoint(x: ox + mw + 8, y: pill.midY - t.size().height / 2))
    // legenda
    let cap = NSAttributedString(string: c.0, attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor(white: 1, alpha: 0.85)])
    cap.draw(at: NSPoint(x: cx - cap.size().width / 2, y: 118))
}
// Linha completa (todos os itens ligados): cache primeiro, rótulos porque há mais de um item.
do {
    let full = NSAttributedString(string: "Cache: 47m  ·  Ctx: 24%  ·  5h: 38% ↻2h09  ·  7d: 52% ↻3d3h",
                                  attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular), .foregroundColor: NSColor.white])
    let cell = 1.8, mw = cell * 13, mh = cell * 8
    let pw = 12 + mw + 8 + full.size().width + 14, pill = NSRect(x: (W - pw) / 2, y: 48, width: pw, height: 30)
    NSColor(white: 1, alpha: 0.16).setFill()
    NSBezierPath(roundedRect: pill, xRadius: 9, yRadius: 9).fill()
    let ox = pill.minX + 12, oy = pill.midY - mh / 2
    drawMascot(ox: ox, oy: oy, cell: cell, color: heat(68))
    full.draw(at: NSPoint(x: ox + mw + 8, y: pill.midY - full.size().height / 2))
    let cap = NSAttributedString(string: "all items on (labels appear when more than one item is shown)", attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor(white: 1, alpha: 0.85)])
    cap.draw(at: NSPoint(x: (W - cap.size().width) / 2, y: 18))
}
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/images/menubar.png"))
print("OK docs/images/menubar.png")
