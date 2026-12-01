import Foundation

/// Limite de uso do plano (5 horas ou semanal).
struct Limit: Equatable {
    var percent: Double          // 0...100
    var resetsAt: Date?
}
