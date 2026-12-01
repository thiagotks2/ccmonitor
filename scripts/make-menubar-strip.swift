// Gera docs/images/menubar.png: ilustração do ícone da barra de menu em cada temperatura de cache.
// Uso: swift scripts/make-menubar-strip.swift
import AppKit

let grid = ["..XXXXXXXXX..", "..XXXXXXXXX..", "..XXXXXXXXX..", "XXXXXXXXXXXXX", "XXXXXXXXXXXXX",
            "..XXXXXXXXX..", "..XXXXXXXXX..", "..X.X...X.X..", "..X.X...X.X.."]
let eyes: [(Int, Int)] = [(4, 1), (4, 2), (8, 1), (8, 2)]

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

let cells: [(String, Double)] = [("just renewed", 85), ("mid-window", 50), ("cooling", 15), ("cold", 0)]
let W = 800.0, H = 150.0, scale = 2.0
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
    let pillW = 128.0, pillH = 30.0
    let pill = NSRect(x: cx - pillW / 2, y: 78, width: pillW, height: pillH)
    NSColor(white: 1, alpha: 0.16).setFill()
    NSBezierPath(roundedRect: pill, xRadius: 9, yRadius: 9).fill()
    // bichinho
    let cell = 1.7, mw = cell * 13, mh = cell * 9
    let ox = pill.minX + 12, oy = pill.midY - mh / 2
    heat(c.1).setFill()
    for (r, row) in grid.enumerated() { for (col, ch) in row.enumerated() where ch == "X" {
        NSRect(x: ox + Double(col) * cell, y: oy + Double(8 - r) * cell, width: cell, height: cell).fill() } }
    NSColor(white: 0.1, alpha: 0.9).setFill()
    for (col, r) in eyes { NSRect(x: ox + Double(col) * cell, y: oy + Double(8 - r) * cell, width: cell, height: cell).fill() }
    // texto da barra
    let t = NSAttributedString(string: "24%", attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular), .foregroundColor: NSColor.white])
    t.draw(at: NSPoint(x: ox + mw + 8, y: pill.midY - t.size().height / 2))
    // legenda
    let cap = NSAttributedString(string: c.0, attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor(white: 1, alpha: 0.85)])
    cap.draw(at: NSPoint(x: cx - cap.size().width / 2, y: 44))
}
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/images/menubar.png"))
print("OK docs/images/menubar.png")
