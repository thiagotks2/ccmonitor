import SwiftUI

/// Verso do painel: o que mostrar na barra de menu, abrir ao iniciar e sair.
struct SettingsFace: View {
    @ObservedObject var store: Store

    var body: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 10) {
                Text(L.t("Mostrar na barra de menu", "Show in menu bar")).font(.system(size: 13, weight: .semibold))
                ToggleRow(title: L.t("Contexto", "Context"), isOn: $store.menuBar.showContext)
                Divider()
                ToggleRow(title: L.t("5 horas", "5 hours"), isOn: $store.menuBar.showFiveHour)
                Divider()
                ToggleRow(title: L.t("Semanal", "Weekly"), isOn: $store.menuBar.showWeekly)
                Divider()
                ToggleRow(title: L.t("Cache (tempo restante)", "Cache (time left)"), isOn: $store.menuBar.showCache)
                Divider()
                ToggleRow(title: L.t("Cor do ícone pelo cache", "Icon color by cache"), isOn: $store.menuBar.showCacheTemp)
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()

            ToggleRow(title: L.t("Abrir ao iniciar", "Open at login"),
                      isOn: Binding(get: { store.launchAtLogin }, set: { store.setLaunchAtLogin($0) }))
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()

            Button { NSApplication.shared.terminate(nil) } label: {
                HStack(spacing: 10) {
                    IconBadge(symbol: "power", tint: Color(red: 0.88, green: 0.18, blue: 0.18))
                    Text(L.t("Sair do CCMonitor", "Quit CCMonitor")).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("⌘Q").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14).padding(.vertical, 10).glassTile(26).contentShape(Rectangle())
            }
            .buttonStyle(.plain).keyboardShortcut("q")

            PillButton(title: L.t("Concluído", "Done"), action: store.flip)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
