import Foundation
import SwiftData

/// Core SwiftData entity representing a personal loan, borrowing, or split-bill IOU.
@Model
final class IOURecord {
    var id: UUID
    var personName: String
    var transactionTypeRaw: String
    var amount: Decimal
    var transactionDate: Date
    var dueDate: Date
    var category: String
    var recordDescription: String
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Repayment.record)
    var repayments: [Repayment] = []

    init(
        id: UUID = UUID(),
        personName: String,
        transactionType: TransactionType,
        amount: Decimal,
        transactionDate: Date = Date(),
        dueDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date(),
        category: String = "Personal",
        recordDescription: String = "",
        notes: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.personName = personName
        self.transactionTypeRaw = transactionType.rawValue
        self.amount = amount
        self.transactionDate = transactionDate
        self.dueDate = dueDate
        self.category = category
        self.recordDescription = recordDescription
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var transactionType: TransactionType {
        get { TransactionType(rawValue: transactionTypeRaw) ?? .lent }
        set { transactionTypeRaw = newValue.rawValue }
    }

    /// Sum of all recorded repayments for this IOU.
    var totalRepaid: Decimal {
        repayments.reduce(Decimal.zero) { $0 + $1.amount }
    }

    /// Remaining unpaid balance, floored at zero.
    var outstandingAmount: Decimal {
        max(Decimal.zero, amount - totalRepaid)
    }

    /// Normalized completion progress in `[0, 1]`.
    var repaymentProgress: Double {
        guard amount > .zero else { return 0 }
        let paidDouble = NSDecimalNumber(decimal: totalRepaid).doubleValue
        let totalDouble = NSDecimalNumber(decimal: amount).doubleValue
        guard totalDouble > 0 else { return 0 }
        return min(max(paidDouble / totalDouble, 0), 1)
    }

    /// Automatically derived settlement status from original amount and repayments.
    var settlementStatus: SettlementStatus {
        if amount > .zero && outstandingAmount <= .zero {
            return .settled
        }
        if totalRepaid > .zero {
            return .partiallyPaid
        }
        return .pending
    }

    /// Returns whether this record is unsettled and past its due date relative to `referenceDate`.
    func isOverdue(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard settlementStatus != .settled else { return false }
        let dueDay = calendar.startOfDay(for: dueDate)
        let today = calendar.startOfDay(for: referenceDate)
        return dueDay < today
    }

    var isOverdue: Bool {
        isOverdue()
    }

    var isDueToday: Bool {
        guard settlementStatus != .settled else { return false }
        return Calendar.current.isDateInToday(dueDate)
    }

    var sortedRepayments: [Repayment] {
        repayments.sorted { lhs, rhs in
            if lhs.repaymentDate != rhs.repaymentDate {
                return lhs.repaymentDate > rhs.repaymentDate
            }
            return lhs.createdAt > rhs.createdAt
        }
    }
}
