import Foundation

/// Filter options supported in the Records list.
enum RecordFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case lent = "Lent"
    case borrowed = "Borrowed"
    case splitBill = "Split Bill"
    case pending = "Pending"
    case partiallyPaid = "Partially Paid"
    case settled = "Settled"
    case overdue = "Overdue"

    var id: String { rawValue }
}
