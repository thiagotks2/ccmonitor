import SwiftUI

/// Já existe outra status line configurada: deixa o usuário combinar, substituir ou adiar.
struct ConflictTile: View {
    let command: String
    let onResolve: (StatusLineInstaller.Resolution) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconBadge(symbol: "exclamationmark.triangle.fill", tint: .orange)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L.t("Status line já em uso", "Status line already in use")).font(.system(size: 13, weight: .semibold))
                    Text(command).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                }
            }
            Text(L.t("Para mostrar os limites de 5h e semanal, o CCMonitor precisa capturar os dados da status line.",
                     "To show the 5h and weekly limits, CCMonitor needs to capture the status line data."))
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Button(L.t("Combinar", "Combine")) { onResolve(.combine) }.buttonStyle(.borderedProminent)
                Button(L.t("Substituir", "Replace")) { onResolve(.replace) }.buttonStyle(.bordered)
                Button(L.t("Agora não", "Not now"), action: onDismiss).buttonStyle(.borderless)
            }.controlSize(.small)
            Text(L.t("Combinar mantém a sua e adiciona a captura. Substituir usa a do CCMonitor (backup em ~/.claude/settings.json.bak-ccmonitor-<date>).",
                     "Combine keeps yours and adds capture. Replace uses CCMonitor's (backup at ~/.claude/settings.json.bak-ccmonitor-<date>)."))
                .font(.system(size: 10)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}
