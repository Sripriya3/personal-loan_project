import Foundation
import Observation

/// Computes real-time financial metrics, charts data, overdue alerts, and recent activity for the Dashboard.
@MainActor
@Observable
final class DashboardViewModel {
    struct Snapshot {
        let summary: DashboardSummary
        let recentTransactions: [IOURecord]
        let overdueRecords: [IOURecord]
    }

    var summary: DashboardSummary = FinanceCalculationService.calculateDashboardSummary(from: [])
    var recentTransactions: [IOURecord] = []
    var overdueRecords: [IOURecord] = []

    func makeSnapshot(from records: [IOURecord], referenceDate: Date = Date()) -> Snapshot {
        let computedSummary = FinanceCalculationService.calculateDashboardSummary(
            from: records,
            referenceDate: referenceDate
        )

        let recent = Array(
            records
                .sorted { lhs, rhs in
                    if lhs.updatedAt != rhs.updatedAt {
                        return lhs.updatedAt > rhs.updatedAt
                    }
                    return lhs.createdAt > rhs.createdAt
                }
                .prefix(5)
        )

        let overdue = records
            .filter { $0.isOverdue(relativeTo: referenceDate) }
            .sorted { $0.dueDate < $1.dueDate }

        return Snapshot(
            summary: computedSummary,
            recentTransactions: recent,
            overdueRecords: overdue
        )
    }

    func refresh(from records: [IOURecord], referenceDate: Date = Date()) {
        let snapshot = makeSnapshot(from: records, referenceDate: referenceDate)
        summary = snapshot.summary
        recentTransactions = snapshot.recentTransactions
        overdueRecords = snapshot.overdueRecords
    }
}
