import Foundation

/// Filter options supported in the Transactions / Records list.
enum RecordFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case lent = "Lent"
    case borrowed = "Borrowed"
    case splitBill = "Split Bill"
    case upcoming = "Upcoming"
    case dueToday = "Due Today"
    case partiallyPaid = "Partially Paid"
    case settled = "Paid / Settled"
    case overdue = "Overdue"

    var id: String { rawValue }
}

/// Filter options supported in the People & Debt Management screen.
enum PersonFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All People"
    case owesMe = "Owes Me"
    case iOwe = "I Owe"
    case overdue = "Overdue"
    case settled = "Settled"

    var id: String { rawValue }
}
