import SwiftUI
import AppKit
import Combine
import notify

/// Painel flutuante sem moldura nem fundo: só os tiles de vidro aparecem.
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = Store()
    private var item: NSStatusItem!
    private var panel: FloatingPanel!
    private var host: NSHostingController<PopoverView>!
    private var bag = Set<AnyCancellable>()
    private var monitors: [Any] = []
    private var lastHidden = Date.distantPast

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // sem ícone no Dock

        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.imagePosition = .imageLeft
        item.button?.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)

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
        // Gatilho de teste (só com CCMONITOR_DEBUG=1): `notifyutil -p ccmonitor.toggle`
        if ProcessInfo.processInfo.environment["CCMONITOR_DEBUG"] == "1" || Store.demo {
            var token: Int32 = 0
            notify_register_dispatch("ccmonitor.toggle", &token, .main) { [weak self] _ in
                Task { @MainActor in self?.toggle() }
            }
            var token3: Int32 = 0
            notify_register_dispatch("ccmonitor.click", &token3, .main) { [weak self] _ in
                Task { @MainActor in self?.debugClick() }
            }
            var token2: Int32 = 0
            notify_register_dispatch("ccmonitor.flip", &token2, .main) { [weak self] _ in
                Task { @MainActor in withAnimation(.easeInOut(duration: 0.55)) { self?.store.flipped.toggle() } }
            }
        }
        store.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.refresh() }
        }.store(in: &bag)
        refresh()
    }

    /// Abrir o app de novo (duplo clique no Finder/Spotlight) mostra o popover em vez de uma janela vazia.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !panel.isVisible { show() }
        return false
    }

    // MARK: barra de menu

    /// Texto ao lado do ícone, na ordem: cache, contexto, 5h, semanal.
    /// Com mais de um item mostra rótulos ("Cache:", "5h:"…); com um só, apenas o valor.
    private func labelText(_ s: Snapshot) -> String {
        func limit(_ l: Limit?) -> String? {
            guard let l else { return nil }
            let left = l.resetsAt.map { " ↻" + Dur.compact($0.timeIntervalSinceNow) } ?? ""
            return "\(Int(l.percent))%" + left
        }
        var items: [(label: String, value: String)] = []
        if store.showCache, let c = s.active?.cache {
            items.append(("Cache", c.isWarm ? Dur.compact(c.remaining) : L.t("frio", "cold")))
        }
        if store.showContext, let c = s.active { items.append(("Ctx", "\(Int(c.contextPercent))%")) }
        if store.showFiveHour, let v = limit(s.fiveHour) { items.append(("5h", v)) }
        if store.showWeekly, let v = limit(s.weekly) { items.append(("7d", v)) }
        if items.count == 1 { return items[0].value }
        return items.map { "\($0.label): \($0.value)" }.joined(separator: "  ·  ")
    }

    private func refresh() {
        let s = store.snapshot
        item.button?.image = Mascot.menuBarImage(body: store.showCacheTemp ? s.active?.cache.map { NSColor(heatColor($0.heatPercent)) } : nil)
        let t = labelText(s)
        item.button?.title = t.isEmpty ? "" : " " + t
        if panel.isVisible { DispatchQueue.main.async { self.reposition() } }
    }

    // MARK: painel

    /// Teste: lê "x y" (pontos, a partir do canto superior esquerdo do painel) de ~/.ccmonitor/debug-click e clica ali.
    private func debugClick() {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".ccmonitor/debug-click")
        guard let t = try? String(contentsOf: url, encoding: .utf8) else { return }
        let n = t.split(separator: " ").compactMap { Double($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard n.count == 2 else { return }
        let p = NSPoint(x: n[0], y: panel.frame.height - n[1])
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let e = NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                          windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) {
                panel.sendEvent(e)
            }
        }
    }

    @objc private func toggle() {
        if panel.isVisible { hide() }
        else if Date().timeIntervalSince(lastHidden) > 0.25 { show() }
    }

    private var backdrop: NSWindow?

    /// Demo (screenshots): janela com degradê neutro atrás do painel, para o vidro ter o que desfocar.
    private func showDemoBackdrop() {
        guard Store.demo, backdrop == nil, let scr = NSScreen.main else { return }
        let r = NSRect(x: scr.frame.maxX - 780, y: scr.visibleFrame.maxY - 1100, width: 780, height: 1100)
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
        let v = NSImageView(frame: NSRect(origin: .zero, size: r.size))
        v.image = img
        w.contentView = v
        w.orderFront(nil)
        backdrop = w
    }

    /// Demo: grava o frame do painel (coordenadas de tela, origem no topo) para o screencapture.
    private func writeDemoFrame() {
        guard Store.demo, let scr = NSScreen.main else { return }
        let f = panel.frame
        let t = "\(Int(f.minX)) \(Int(scr.frame.height - f.maxY)) \(Int(f.width)) \(Int(f.height))"
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".ccmonitor/demo-frame.txt")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? t.write(to: url, atomically: true, encoding: .utf8)
    }

    private func show() {
        showDemoBackdrop()
        reposition()
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.writeDemoFrame() }
        monitors.append(NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.hide() }
        } as Any)
        monitors.append(NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            if e.keyCode == 53 { self?.hide(); return nil }  // Esc
            return e
        } as Any)
    }

    private func hide() {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        lastHidden = Date()
        store.flipped = false  // sempre reabre na frente
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
    }

    /// Posiciona o painel logo abaixo do item da barra, mantendo-o dentro da tela.
    private func reposition() {
        guard let bw = item.button?.window else { return }
        let size = host.sizeThatFits(in: NSSize(width: 316, height: 4000))
        let br = bw.frame
        var x = br.midX - size.width / 2
        if let vis = (bw.screen ?? NSScreen.main)?.visibleFrame {
            x = min(max(x, vis.minX + 4), vis.maxX - size.width - 4)
        }
        panel.setFrame(NSRect(x: x, y: br.minY - size.height - 2, width: size.width, height: size.height), display: true)
    }
}
