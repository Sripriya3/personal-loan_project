import Foundation

/// Sorting options supported in the Records list.
enum RecordSortOption: String, CaseIterable, Identifiable, Sendable {
    case newestFirst = "Newest First"
    case oldestFirst = "Oldest First"
    case highestAmount = "Highest Amount"
    case lowestAmount = "Lowest Amount"
    case dueDate = "Due Date"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .newestFirst:
            return "arrow.down.circle"
        case .oldestFirst:
            return "arrow.up.circle"
        case .highestAmount:
            return "indianrupeesign.circle"
        case .lowestAmount:
            return "chart.bar"
        case .dueDate:
            return "calendar.badge.clock"
        }
    }
}
