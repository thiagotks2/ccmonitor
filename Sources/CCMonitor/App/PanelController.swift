import AppKit
import SwiftUI

/// Painel sem borda e transparente: só os tiles de vidro aparecem.
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Ciclo de vida do painel: abrir/fechar sob o item da barra, posição, e fechar ao clicar fora, Esc ou trocar de app.
@MainActor
final class PanelController {
    private static let width: CGFloat = 316
    private static let maxHeight: CGFloat = 4000

    private let panel: FloatingPanel
    private let host: NSHostingController<PopoverView>
    private let store: Store
    private let anchorWindow: () -> NSWindow?
    private let demo: DemoStaging?
    private var monitors: [Any] = []
    private var lastHidden = Date.distantPast

    init(store: Store, anchorWindow: @escaping () -> NSWindow?, demo: DemoStaging?) {
        self.store = store
        self.anchorWindow = anchorWindow
        self.demo = demo
        host = NSHostingController(rootView: PopoverView(store: store))
        host.sizingOptions = []
        panel = FloatingPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .popUpMenu
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentViewController = host
        // Clicar fora do app desativa-o: fecha o painel.
        NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.hide() }
        }
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() {
        if isVisible { hide() }
        else if Date().timeIntervalSince(lastHidden) > 0.25 { show() }   // o clique que fechou não reabre
    }

    func show() {
        demo?.showBackdrop()
        reposition()
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self else { return }
            self.demo?.writeFrame(of: self.panel.frame)
        }
        monitors.append(NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.hide() }
        } as Any)
        monitors.append(NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            if e.keyCode == 53 { self?.hide(); return nil }  // Esc
            return e
        } as Any)
    }

    func hide() {
        guard isVisible else { return }
        panel.orderOut(nil)
        lastHidden = Date()
        store.flipped = false  // sempre reabre na frente
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
    }

    func repositionIfVisible() {
        if isVisible { DispatchQueue.main.async { self.reposition() } }
    }

    /// Posiciona o painel logo abaixo do item da barra, mantendo-o dentro da tela.
    private func reposition() {
        guard let bar = anchorWindow() else { return }
        let size = host.sizeThatFits(in: NSSize(width: Self.width, height: Self.maxHeight))
        let anchor = bar.frame
        var x = anchor.midX - size.width / 2
        if let visible = (bar.screen ?? NSScreen.main)?.visibleFrame {
            x = min(max(x, visible.minX + 4), visible.maxX - size.width - 4)
        }
        panel.setFrame(NSRect(x: x, y: anchor.minY - size.height - 2, width: size.width, height: size.height), display: true)
    }

    /// Teste: clica no ponto (a partir do canto superior esquerdo do painel).
    func click(atTopLeft point: NSPoint) {
        let p = NSPoint(x: point.x, y: panel.frame.height - point.y)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let e = NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                          windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) {
                panel.sendEvent(e)
            }
        }
    }
}
