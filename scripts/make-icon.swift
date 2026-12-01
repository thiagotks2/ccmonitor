// Gera Resources/AppIcon.icns. Uso: swift scripts/make-icon.swift
import AppKit

let grid = [
    "..XXXXXXXXX..",
    "..XXXXXXXXX..",
    "..XXXXXXXXX..",
    "XXXXXXXXXXXXX",
    "XXXXXXXXXXXXX",
    "..XXXXXXXXX..",
    "..XXXXXXXXX..",
    "..X.X...X.X..",
    "..X.X...X.X..",
]
let eyes: [(Int, Int)] = [(4, 1), (4, 2), (8, 1), (8, 2)]

func png(size px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let s = CGFloat(px) / 1024
    let cg = ctx.cgContext
    cg.scaleBy(x: s, y: s)

    // Quadrado macOS: 824pt em canvas 1024, canto ~22.4%
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let path = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

    // Sombra externa
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: NSColor.black.withAlphaComponent(0.35).cgColor)
    NSColor.black.setFill(); path.fill()
    cg.restoreGState()

    // Fundo
    cg.saveGState(); path.addClip()
    NSGradient(colors: [NSColor(red: 0.25, green: 0.20, blue: 0.17, alpha: 1), NSColor(red: 0.10, green: 0.08, blue: 0.07, alpha: 1)])!
        .draw(in: body, angle: -90)
    // brilho suave no topo
    NSGradient(colors: [NSColor.white.withAlphaComponent(0.10), NSColor.white.withAlphaComponent(0)])!
        .draw(in: NSRect(x: 100, y: 520, width: 824, height: 404), angle: -90)
    cg.restoreGState()

    // Borda interna fina
    cg.saveGState(); path.addClip()
    NSColor.white.withAlphaComponent(0.14).setStroke()
    path.lineWidth = 3; path.stroke()
    cg.restoreGState()

    // Personagem
    let cell: CGFloat = 46
    let w = cell * 13, h = cell * 9
    let ox = (1024 - w) / 2, oy = (1024 - h) / 2 - 6
    let creature = NSBezierPath()
    for (r, row) in grid.enumerated() {
        for (c, ch) in row.enumerated() where ch == "X" {
            creature.appendRect(NSRect(x: ox + CGFloat(c) * cell, y: oy + CGFloat(8 - r) * cell, width: cell + 0.6, height: cell + 0.6))
        }
    }
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: NSColor(red: 0.85, green: 0.35, blue: 0.2, alpha: 0.45).cgColor)
    NSColor(red: 0.85, green: 0.47, blue: 0.34, alpha: 1).setFill(); creature.fill()
    cg.restoreGState()
    cg.saveGState(); creature.addClip()
    NSGradient(colors: [NSColor(red: 0.93, green: 0.56, blue: 0.41, alpha: 1), NSColor(red: 0.80, green: 0.40, blue: 0.27, alpha: 1)])!
        .draw(in: NSRect(x: ox, y: oy, width: w, height: h), angle: -90)
    cg.restoreGState()
    NSColor(red: 0.12, green: 0.09, blue: 0.08, alpha: 1).setFill()
    for (c, r) in eyes {
        NSRect(x: ox + CGFloat(c) * cell, y: oy + CGFloat(8 - r) * cell, width: cell + 0.6, height: cell + 0.6).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
let set = "build/AppIcon.iconset"
try? fm.removeItem(atPath: set)
try! fm.createDirectory(atPath: set, withIntermediateDirectories: true)
for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
                   ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    try! png(size: px).write(to: URL(fileURLWithPath: "\(set)/icon_\(name).png"))
}
try! png(size: 1024).write(to: URL(fileURLWithPath: "build/AppIcon-preview.png"))
let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", set, "-o", "Resources/AppIcon.icns"]
try! p.run(); p.waitUntilExit()
print("OK Resources/AppIcon.icns")
