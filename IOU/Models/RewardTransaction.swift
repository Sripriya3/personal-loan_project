import Foundation
import SwiftData

/// Reward rule categories used to prevent duplicate allocations and explain earned points.
enum RewardRuleType: String, Codable, CaseIterable, Sendable {
    case repaymentRecorded = "repayment_recorded"
    case beforeDueDateBonus = "before_due_date_bonus"
    case fullLoanRepaid = "full_loan_repaid"
    case iouSettledBonus = "iou_settled_bonus"
    case threeConsecutiveOnTime = "three_consecutive_on_time"

    var defaultPoints: Int {
        switch self {
        case .repaymentRecorded: return 10
        case .beforeDueDateBonus: return 20
        case .fullLoanRepaid: return 30
        case .iouSettledBonus: return 30
        case .threeConsecutiveOnTime: return 25
        }
    }

    var title: String {
        switch self {
        case .repaymentRecorded: return "Successful Repayment"
        case .beforeDueDateBonus: return "On-Time Repayment Bonus"
        case .fullLoanRepaid: return "Full Loan Paid Off"
        case .iouSettledBonus: return "IOU Settled in Full"
        case .threeConsecutiveOnTime: return "3-Streak On-Time Bonus"
        }
    }
}

/// Persistent reward transaction history item stored in SwiftData.
@Model
final class RewardTransaction {
    var id: UUID
    var points: Int
    var reason: String
    var ruleTypeRaw: String
    var sourceRecordId: UUID
    var sourceRepaymentId: UUID?
    var uniquenessKey: String
    var earnedAt: Date

    init(
        id: UUID = UUID(),
        points: Int,
        reason: String,
        ruleType: RewardRuleType,
        sourceRecordId: UUID,
        sourceRepaymentId: UUID? = nil,
        uniquenessKey: String,
        earnedAt: Date = Date()
    ) {
        self.id = id
        self.points = points
        self.reason = reason
        self.ruleTypeRaw = ruleType.rawValue
        self.sourceRecordId = sourceRecordId
        self.sourceRepaymentId = sourceRepaymentId
        self.uniquenessKey = uniquenessKey
        self.earnedAt = earnedAt
    }

    var ruleType: RewardRuleType {
        RewardRuleType(rawValue: ruleTypeRaw) ?? .repaymentRecorded
    }
}
