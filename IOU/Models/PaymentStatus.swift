import Foundation

/// Detailed due-date aware payment status for loans and IOUs.
enum PaymentStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case upcoming = "Upcoming"
    case dueToday = "Due Today"
    case partiallyPaid = "Partially Paid"
    case paid = "Paid"
    case overdue = "Overdue"

    var id: String { rawValue }
    var displayName: String { rawValue }

    var systemImage: String {
        switch self {
        case .upcoming:
            return "calendar.badge.clock"
        case .dueToday:
            return "clock.badge.exclamationmark.fill"
        case .partiallyPaid:
            return "chart.pie.fill"
        case .paid:
            return "checkmark.seal.fill"
        case .overdue:
            return "exclamationmark.triangle.fill"
        }
    }
}
