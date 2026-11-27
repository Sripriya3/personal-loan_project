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
    var paymentFrequencyRaw: String = PaymentFrequency.oneTime.rawValue
    var category: String
    var recordDescription: String
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    var person: PersonProfile?

    @Relationship(deleteRule: .cascade, inverse: \Repayment.record)
    var repayments: [Repayment] = []

    init(
        id: UUID = UUID(),
        personName: String,
        transactionType: TransactionType,
        amount: Decimal,
        transactionDate: Date = Date(),
        dueDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date(),
        paymentFrequency: PaymentFrequency = .oneTime,
        category: String = "Personal",
        recordDescription: String = "",
        notes: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        person: PersonProfile? = nil
    ) {
        self.id = id
        self.personName = personName
        self.transactionTypeRaw = transactionType.rawValue
        self.amount = amount
        self.transactionDate = transactionDate
        self.dueDate = dueDate
        self.paymentFrequencyRaw = paymentFrequency.rawValue
        self.category = category
        self.recordDescription = recordDescription
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.person = person
    }

    var transactionType: TransactionType {
        get { TransactionType(rawValue: transactionTypeRaw) ?? .lent }
        set { transactionTypeRaw = newValue.rawValue }
    }

    var paymentFrequency: PaymentFrequency {
        get { PaymentFrequency(rawValue: paymentFrequencyRaw) ?? .oneTime }
        set { paymentFrequencyRaw = newValue.rawValue }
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

    /// Automatically derived due-date aware payment status relative to `referenceDate`.
    func paymentStatus(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> PaymentStatus {
        if amount > .zero && outstandingAmount <= .zero {
            return .paid
        }
        let dueDay = calendar.startOfDay(for: dueDate)
        let today = calendar.startOfDay(for: referenceDate)

        if dueDay < today {
            return .overdue
        }
        if dueDay == today {
            return .dueToday
        }
        if totalRepaid > .zero {
            return .partiallyPaid
        }
        return .upcoming
    }

    var paymentStatus: PaymentStatus {
        paymentStatus()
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

    /// Whole calendar days overdue (0 when settled or not overdue).
    func overdueDays(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> Int {
        guard isOverdue(relativeTo: referenceDate, calendar: calendar) else { return 0 }
        let dueDay = calendar.startOfDay(for: dueDate)
        let today = calendar.startOfDay(for: referenceDate)
        return max(0, calendar.dateComponents([.day], from: dueDay, to: today).day ?? 0)
    }

    /// Whole calendar days remaining until due date (negative when overdue).
    func daysUntilDue(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> Int {
        let dueDay = calendar.startOfDay(for: dueDate)
        let today = calendar.startOfDay(for: referenceDate)
        return calendar.dateComponents([.day], from: today, to: dueDay).day ?? 0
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
