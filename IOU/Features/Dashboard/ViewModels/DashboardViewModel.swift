import Foundation
import Observation

/// Computes real-time financial metrics, due monitoring, rewards summary, and recent activity for Home.
@MainActor
@Observable
final class DashboardViewModel {
    struct Snapshot {
        let summary: DashboardSummary
        let dueReport: DueMonitoringReport
        let rewardSummary: RewardDashboardSummary
        let recentTransactions: [IOURecord]
        let overdueRecords: [IOURecord]
    }

    var summary: DashboardSummary = FinanceCalculationService.calculateDashboardSummary(from: [])
    var recentTransactions: [IOURecord] = []
    var overdueRecords: [IOURecord] = []

    func makeSnapshot(
        from records: [IOURecord],
        rewards: [RewardTransaction] = [],
        rewardService: RewardPointsService? = nil,
        referenceDate: Date = Date()
    ) -> Snapshot {
        let computedSummary = FinanceCalculationService.calculateDashboardSummary(
            from: records,
            referenceDate: referenceDate
        )
        let dueReport = DueDateMonitoringService.evaluate(
            records: records,
            referenceDate: referenceDate
        )
        let rewardSummary: RewardDashboardSummary
        if let rewardService {
            rewardSummary = rewardService.calculateSummary(
                records: records,
                rewards: rewards,
                referenceDate: referenceDate
            )
        } else {
            rewardSummary = RewardDashboardSummary(
                totalPoints: rewards.reduce(0) { $0 + $1.points },
                pointsThisMonth: 0,
                totalSuccessfulRepayments: 0,
                onTimeRepaymentCount: 0,
                onTimeRepaymentPercentage: 0,
                currentLevel: AchievementLevel.level(for: rewards.reduce(0) { $0 + $1.points }),
                nextLevel: AchievementLevel.level(for: rewards.reduce(0) { $0 + $1.points }).nextLevel,
                progressToNextLevel: AchievementLevel.progressToNextLevel(for: rewards.reduce(0) { $0 + $1.points }),
                pointsToNextLevel: AchievementLevel.pointsRemainingForNextLevel(for: rewards.reduce(0) { $0 + $1.points }),
                currentOnTimeStreak: 0,
                recentTransactions: rewards
            )
        }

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

        return Snapshot(
            summary: computedSummary,
            dueReport: dueReport,
            rewardSummary: rewardSummary,
            recentTransactions: recent,
            overdueRecords: dueReport.overduePayments
        )
    }

    func refresh(from records: [IOURecord], referenceDate: Date = Date()) {
        let snapshot = makeSnapshot(from: records, referenceDate: referenceDate)
        summary = snapshot.summary
        recentTransactions = snapshot.recentTransactions
        overdueRecords = snapshot.overdueRecords
    }

    static func greeting(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: date)
        switch hour {
        case 5..<12:
            return "Good Morning"
        case 12..<17:
            return "Good Afternoon"
        case 17..<22:
            return "Good Evening"
        default:
            return "Good Night"
        }
    }
}
