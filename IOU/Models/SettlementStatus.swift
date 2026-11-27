import Foundation

/// Tracks the settlement lifecycle of an IOU record.
enum SettlementStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case pending = "Pending"
    case partiallyPaid = "Partially Paid"
    case settled = "Settled"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var systemImage: String {
        switch self {
        case .pending:
            return "clock.fill"
        case .partiallyPaid:
            return "chart.pie.fill"
        case .settled:
            return "checkmark.seal.fill"
        }
    }
}
