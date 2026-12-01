import Foundation

/// "Abrir ao iniciar o Mac".
protocol LoginItemControlling {
    var isEnabled: Bool { get }
    func setEnabled(_ on: Bool) throws
}
