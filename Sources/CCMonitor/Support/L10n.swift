import Foundation

/// Idioma automático: português (qualquer variante pt-*) se for o idioma preferido do sistema; senão inglês.
enum L {
    static let isPT = Locale.preferredLanguages.first?.lowercased().hasPrefix("pt") ?? false
    static func t(_ pt: String, _ en: String) -> String { isPT ? pt : en }
}
