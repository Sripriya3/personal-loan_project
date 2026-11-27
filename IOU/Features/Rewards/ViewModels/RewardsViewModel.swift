import Foundation
import Observation

/// Computes reward points, level progression, streaks, and points history for the Rewards tab.
@MainActor
@Observable
final class RewardsViewModel {
    func summary(from container: DependencyContainer, referenceDate: Date = Date()) -> RewardDashboardSummary {
        container.rewardPointsService.calculateSummary(
            records: container.records,
            rewards: container.rewardTransactions,
            referenceDate: referenceDate
        )
    }
}
