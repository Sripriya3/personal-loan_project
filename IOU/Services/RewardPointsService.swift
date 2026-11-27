import Foundation

/// Aggregated metrics displayed on the Rewards dashboard and Home reward card.
struct RewardDashboardSummary: Equatable {
    let totalPoints: Int
    let pointsThisMonth: Int
    let totalSuccessfulRepayments: Int
    let onTimeRepaymentCount: Int
    let onTimeRepaymentPercentage: Double
    let currentLevel: AchievementLevel
    let nextLevel: AchievementLevel?
    let progressToNextLevel: Double
    let pointsToNextLevel: Int
    let currentOnTimeStreak: Int
    let recentTransactions: [RewardTransaction]
}

/// Manages gamified reward point allocation, duplicate prevention, streaks, and achievement levels.
@MainActor
final class RewardPointsService {
    private let persistenceService: PersistenceService

    init(persistenceService: PersistenceService) {
        self.persistenceService = persistenceService
    }

    /// Evaluates a newly persisted repayment and awards applicable points atomically without duplicates.
    @discardableResult
    func processRewards(
        for repayment: Repayment,
        on record: IOURecord,
        calendar: Calendar = .current
    ) throws -> [RewardTransaction] {
        // Only award points for valid, persisted records and positive repayments.
        guard record.amount > .zero, repayment.amount > .zero else {
            return []
        }

        let existingRewards = try persistenceService.fetchAllRewardTransactions()
        var existingKeys = Set(existingRewards.map(\.uniquenessKey))
        var newlyAwarded: [RewardTransaction] = []

        func awardIfUnique(
            rule: RewardRuleType,
            points: Int? = nil,
            reason: String,
            repaymentId: UUID?,
            keySuffix: String? = nil
        ) throws {
            let suffix = keySuffix ?? (repaymentId?.uuidString ?? "record")
            let key = "\(rule.rawValue)-\(record.id.uuidString)-\(suffix)"
            guard !existingKeys.contains(key) else { return }

            let tx = RewardTransaction(
                points: points ?? rule.defaultPoints,
                reason: reason,
                ruleType: rule,
                sourceRecordId: record.id,
                sourceRepaymentId: repaymentId,
                uniquenessKey: key,
                earnedAt: Date()
            )
            try persistenceService.insertRewardTransaction(tx)
            existingKeys.insert(key)
            newlyAwarded.append(tx)
        }

        // 1. Successful repayment: +10 points
        try awardIfUnique(
            rule: .repaymentRecorded,
            reason: "Repayment recorded for \(record.personName)",
            repaymentId: repayment.id
        )

        // 2. Completed on or before due date: +20 bonus points
        let isOnTime = Self.isOnTime(repaymentDate: repayment.repaymentDate, dueDate: record.dueDate, calendar: calendar)
        if isOnTime {
            try awardIfUnique(
                rule: .beforeDueDateBonus,
                reason: "On-time payment for \(record.personName)",
                repaymentId: repayment.id
            )
        }

        // 3 & 4. Full outstanding balance settled (+30 bonus points)
        if record.settlementStatus == .settled {
            if record.transactionType == .borrowed {
                try awardIfUnique(
                    rule: .fullLoanRepaid,
                    reason: "Paid full loan owed to \(record.personName)",
                    repaymentId: nil,
                    keySuffix: "settled"
                )
            } else {
                try awardIfUnique(
                    rule: .iouSettledBonus,
                    reason: "Settled IOU with \(record.personName)",
                    repaymentId: nil,
                    keySuffix: "settled"
                )
            }
        }

        // 5. Maintain 3 consecutive on-time repayments: +25 bonus points per 3-streak milestone
        if isOnTime {
            let allRecords = try persistenceService.fetchAllRecords()
            let streak = Self.calculateCurrentOnTimeStreak(across: allRecords, calendar: calendar)
            if streak > 0 && streak % 3 == 0 {
                try awardIfUnique(
                    rule: .threeConsecutiveOnTime,
                    reason: "\(streak) consecutive on-time repayments!",
                    repaymentId: repayment.id,
                    keySuffix: "streak-\(streak)-\(repayment.id.uuidString)"
                )
            }
        }

        return newlyAwarded
    }

    func calculateSummary(
        records: [IOURecord],
        rewards: [RewardTransaction],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> RewardDashboardSummary {
        let totalPoints = rewards.reduce(0) { $0 + $1.points }

        let currentMonthComponents = calendar.dateComponents([.year, .month], from: referenceDate)
        let pointsThisMonth = rewards.reduce(0) { partial, item in
            let itemComponents = calendar.dateComponents([.year, .month], from: item.earnedAt)
            if itemComponents.year == currentMonthComponents.year && itemComponents.month == currentMonthComponents.month {
                return partial + item.points
            }
            return partial
        }

        let allRepaymentsWithRecord = records.flatMap { record in
            record.repayments.map { ($0, record) }
        }
        let totalRepayments = allRepaymentsWithRecord.count
        let onTimeCount = allRepaymentsWithRecord.filter { repayment, record in
            Self.isOnTime(repaymentDate: repayment.repaymentDate, dueDate: record.dueDate, calendar: calendar)
        }.count

        let onTimePercentage: Double
        if totalRepayments > 0 {
            onTimePercentage = (Double(onTimeCount) / Double(totalRepayments)) * 100.0
        } else {
            onTimePercentage = 0
        }

        let currentLevel = AchievementLevel.level(for: totalPoints)
        let sortedRecent = rewards.sorted { $0.earnedAt > $1.earnedAt }

        return RewardDashboardSummary(
            totalPoints: totalPoints,
            pointsThisMonth: pointsThisMonth,
            totalSuccessfulRepayments: totalRepayments,
            onTimeRepaymentCount: onTimeCount,
            onTimeRepaymentPercentage: onTimePercentage,
            currentLevel: currentLevel,
            nextLevel: currentLevel.nextLevel,
            progressToNextLevel: AchievementLevel.progressToNextLevel(for: totalPoints),
            pointsToNextLevel: AchievementLevel.pointsRemainingForNextLevel(for: totalPoints),
            currentOnTimeStreak: Self.calculateCurrentOnTimeStreak(across: records, calendar: calendar),
            recentTransactions: sortedRecent
        )
    }

    // MARK: - Helpers

    static func isOnTime(repaymentDate: Date, dueDate: Date, calendar: Calendar = .current) -> Bool {
        calendar.startOfDay(for: repaymentDate) <= calendar.startOfDay(for: dueDate)
    }

    static func calculateCurrentOnTimeStreak(across records: [IOURecord], calendar: Calendar = .current) -> Int {
        let chronological = records
            .flatMap { record in record.repayments.map { (repayment: $0, dueDate: record.dueDate) } }
            .sorted {
                if $0.repayment.repaymentDate != $1.repayment.repaymentDate {
                    return $0.repayment.repaymentDate > $1.repayment.repaymentDate
                }
                return $0.repayment.createdAt > $1.repayment.createdAt
            }

        var streak = 0
        for item in chronological {
            if isOnTime(repaymentDate: item.repayment.repaymentDate, dueDate: item.dueDate, calendar: calendar) {
                streak += 1
            } else {
                break
            }
        }
        return streak
    }
}
