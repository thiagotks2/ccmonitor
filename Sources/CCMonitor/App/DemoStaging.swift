import AppKit

/// Só no modo demo (CCMONITOR_DEMO=1): prepara o cenário das capturas de tela do README.
@MainActor
final class DemoStaging {
    private let paths: AppPaths
    private var backdrop: NSWindow?

    init(paths: AppPaths) { self.paths = paths }

    /// Janela com degradê neutro atrás do painel, para o vidro ter o que desfocar.
    func showBackdrop() {
        guard backdrop == nil, let screen = NSScreen.main else { return }
        let r = NSRect(x: screen.frame.maxX - 780, y: screen.visibleFrame.maxY - 1100, width: 780, height: 1100)
        let w = NSWindow(contentRect: r, styleMask: .borderless, backing: .buffered, defer: false)
        w.level = .floating
        w.ignoresMouseEvents = true
        w.isOpaque = true
        w.hasShadow = false
        let img = NSImage(size: r.size, flipped: false) { rect in
            NSGradient(colors: [NSColor(red: 0.20, green: 0.13, blue: 0.52, alpha: 1),
                                NSColor(red: 0.10, green: 0.32, blue: 0.78, alpha: 1),
                                NSColor(red: 0.62, green: 0.26, blue: 0.58, alpha: 1)])!.draw(in: rect, angle: -60)
            for (c, p, rad) in [(NSColor(red: 0.95, green: 0.55, blue: 0.40, alpha: 0.35), NSPoint(x: 120, y: 250), 260.0),
                                (NSColor(red: 0.30, green: 0.80, blue: 0.95, alpha: 0.30), NSPoint(x: 640, y: 800), 280.0)] as [(NSColor, NSPoint, Double)] {
                NSGradient(colors: [c, c.withAlphaComponent(0)])!.draw(fromCenter: p, radius: 0, toCenter: p, radius: CGFloat(rad), options: [])
            }
            return true
        }
        let view = NSImageView(frame: NSRect(origin: .zero, size: r.size))
        view.image = img
        w.contentView = view
        w.orderFront(nil)
        backdrop = w
    }

    /// Grava o frame do painel (coordenadas de tela, origem no topo) para o screencapture.
    func writeFrame(of frame: NSRect) {
        guard let screen = NSScreen.main else { return }
        let text = "\(Int(frame.minX)) \(Int(screen.frame.height - frame.maxY)) \(Int(frame.width)) \(Int(frame.height))"
        try? FileManager.default.createDirectory(at: paths.demoFrameFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? text.write(to: paths.demoFrameFile, atomically: true, encoding: .utf8)
    }
}
