import AppKit
import Combine

/// Item da barra de menu: mascote (cor = temperatura do cache) + texto, atualizados quando o `Store` muda.
@MainActor
final class MenuBarController {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let store: Store
    private var bag = Set<AnyCancellable>()
    /// Chamado depois de cada atualização (o painel se reposiciona, pois o item muda de largura).
    var onUpdate: () -> Void = {}

    var window: NSWindow? { item.button?.window }

    init(store: Store, onToggle: @escaping () -> Void) {
        self.store = store
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.imagePosition = .imageLeft
        item.button?.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        toggle = onToggle
        // objectWillChange dispara antes da mudança: atualiza no próximo ciclo para ler o valor novo.
        store.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.update() }
        }.store(in: &bag)
        update()
    }

    private var toggle: () -> Void = {}
    @objc private func clicked() { toggle() }

    func update() {
        let snapshot = store.snapshot
        item.button?.image = Mascot.menuBarImage(body: store.menuBar.showCacheTemp ? snapshot.active?.cache.map { NSColor(heatColor($0.heatPercent)) } : nil)
        let text = MenuBarLabel.text(snapshot, store.menuBar)
        item.button?.title = text.isEmpty ? "" : " " + text
        onUpdate()
    }
}
