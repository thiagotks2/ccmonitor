import AppKit

/// Só monta as peças: ambiente → serviços → controladores da barra de menu e do painel.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let env = AppEnvironment()
    private var services: AppComposition.Services!
    private var menuBar: MenuBarController!
    private var panel: PanelController!
    private var debugHooks: DebugHooks?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // sem ícone no Dock
        services = AppComposition.makeServices(env)
        let store = services.store

        panel = PanelController(store: store, anchorWindow: { [weak self] in self?.menuBar.window },
                                demo: env.isDemo ? DemoStaging(paths: env.paths) : nil)
        menuBar = MenuBarController(store: store, onToggle: { [weak self] in self?.panel.toggle() })
        menuBar.onUpdate = { [weak self] in self?.panel.repositionIfVisible() }

        if env.debugHooksEnabled {
            debugHooks = DebugHooks(paths: env.paths, actions: .init(
                toggle: { [weak self] in self?.panel.toggle() },
                flip: { store.flip() },
                click: { [weak self] x, y in self?.panel.click(atTopLeft: NSPoint(x: x, y: y)) }))
        }
    }

    /// Abrir o app de novo (duplo clique no Finder/Spotlight) mostra o painel em vez de uma janela vazia.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !panel.isVisible { panel.show() }
        return false
    }
}
