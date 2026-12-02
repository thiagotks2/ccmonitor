import SwiftUI

/// Aviso quando o Claude Code não está instalado (não existe ~/.claude).
struct NoClaudeCodeTile: View {
    static let command = "curl -fsSL https://claude.ai/install.sh | bash"
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                IconBadge(symbol: "exclamationmark.triangle.fill", tint: .orange)
                Text(L.t("Claude Code não encontrado", "Claude Code not found")).font(.system(size: 13, weight: .semibold))
            }
            Text(L.t("O CCMonitor mostra dados do Claude Code. Para instalar, rode no Terminal:",
                     "CCMonitor shows data from Claude Code. To install it, run this in Terminal:"))
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Text(NoClaudeCodeTile.command).font(.system(size: 10, design: .monospaced)).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button(L.t("Copiar", "Copy")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(NoClaudeCodeTile.command, forType: .string)
                }.buttonStyle(.bordered).controlSize(.small)
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            Text(L.t("Depois, abra uma sessão (comando claude): a configuração é feita sozinha, sem reabrir o app.",
                     "Then start a session (the claude command): setup happens automatically, no need to reopen this app."))
                .font(.system(size: 10)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
            Link(L.t("Outras formas de instalar", "Other ways to install"), destination: URL(string: "https://claude.com/claude-code")!)
                .font(.system(size: 11))
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).glassTile()
    }
}
