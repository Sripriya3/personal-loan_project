import Foundation

/// Categorizes how money flows in an IOU transaction.
enum TransactionType: String, Codable, CaseIterable, Identifiable, Sendable {
    case lent = "Lent"
    case borrowed = "Borrowed"
    case splitBill = "Split Bill"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var shortLabel: String {
        switch self {
        case .lent:
            return "Lent"
        case .borrowed:
            return "Borrowed"
        case .splitBill:
            return "Split"
        }
    }

    /// Returns true when the counterparty owes the user money (Lent or Split Bill share).
    var isReceivable: Bool {
        switch self {
        case .lent, .splitBill:
            return true
        case .borrowed:
            return false
        }
    }

    var systemImage: String {
        switch self {
        case .lent:
            return "arrow.up.right.circle.fill"
        case .borrowed:
            return "arrow.down.left.circle.fill"
        case .splitBill:
            return "person.2.circle.fill"
        }
    }
}
