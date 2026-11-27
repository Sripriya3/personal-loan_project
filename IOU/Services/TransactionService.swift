import Foundation

/// Monthly repayment trend data point for Analytics charts.
struct MonthlyTrendPoint: Identifiable, Equatable {
    let id: String
    let monthLabel: String
    let monthStart: Date
    let lentRepaid: Decimal
    let borrowedRepaid: Decimal

    var totalRepaid: Decimal {
        lentRepaid + borrowedRepaid
    }
}

/// Comprehensive analytics computed from live SwiftData records and repayments.
struct TransactionAnalyticsSummary: Equatable {
    let totalLent: Decimal
    let totalBorrowed: Decimal
    let totalRecovered: Decimal
    let totalPayablesRepaid: Decimal
    let outstandingReceivables: Decimal
    let outstandingPayables: Decimal
    let totalOutstandingDebt: Decimal
    let onTimePaymentPercentage: Double
    let overdueCount: Int
    let overdueAmount: Decimal
    let monthlyTrends: [MonthlyTrendPoint]
}

/// Unified transaction coordinator integrating persistence, duplicate checks, rewards, people, and notifications.
@MainActor
final class TransactionService {
    let persistenceService: PersistenceService
    let rewardPointsService: RewardPointsService
    let notificationService: NotificationServicing

    init(
        persistenceService: PersistenceService,
        rewardPointsService: RewardPointsService,
        notificationService: NotificationServicing
    ) {
        self.persistenceService = persistenceService
        self.rewardPointsService = rewardPointsService
        self.notificationService = notificationService
    }

    /// Detects an identical transaction on the same day to prevent accidental duplicate submissions.
    func findPotentialDuplicate(
        personName: String,
        transactionType: TransactionType,
        amount: Decimal,
        transactionDate: Date,
        in records: [IOURecord],
        calendar: Calendar = .current
    ) -> IOURecord? {
        let normalizedName = personName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let roundedAmount = amount.roundedCurrency
        return records.first { existing in
            existing.personName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normalizedName
                && existing.transactionType == transactionType
                && existing.amount.roundedCurrency == roundedAmount
                && calendar.isDate(existing.transactionDate, inSameDayAs: transactionDate)
        }
    }

    @discardableResult
    func createTransaction(
        personName: String,
        transactionType: TransactionType,
        amount: Decimal,
        transactionDate: Date,
        dueDate: Date,
        paymentFrequency: PaymentFrequency,
        category: String,
        description: String,
        notes: String,
        notificationsEnabled: Bool
    ) throws -> IOURecord {
        let record = try persistenceService.createRecord(
            personName: personName,
            transactionType: transactionType,
            amount: amount,
            transactionDate: transactionDate,
            dueDate: dueDate,
            paymentFrequency: paymentFrequency,
            category: category,
            description: description,
            notes: notes
        )

        Task {
            await notificationService.scheduleReminders(for: record, enabled: notificationsEnabled)
        }
        return record
    }

    @discardableResult
    func recordRepayment(
        to record: IOURecord,
        amount: Decimal,
        repaymentDate: Date,
        notes: String,
        notificationsEnabled: Bool
    ) throws -> (repayment: Repayment, awardedRewards: [RewardTransaction]) {
        let repayment = try persistenceService.addRepayment(
            to: record,
            amount: amount,
            repaymentDate: repaymentDate,
            notes: notes
        )
        let rewards = try rewardPointsService.processRewards(for: repayment, on: record)

        Task {
            await notificationService.scheduleReminders(for: record, enabled: notificationsEnabled)
        }

        return (repayment, rewards)
    }

    func updateTransaction(
        _ record: IOURecord,
        personName: String,
        amount: Decimal,
        dueDate: Date,
        paymentFrequency: PaymentFrequency,
        description: String,
        category: String,
        notes: String,
        notificationsEnabled: Bool
    ) throws {
        try persistenceService.updateRecord(
            record,
            personName: personName,
            amount: amount,
            dueDate: dueDate,
            paymentFrequency: paymentFrequency,
            description: description,
            category: category,
            notes: notes
        )
        Task {
            await notificationService.scheduleReminders(for: record, enabled: notificationsEnabled)
        }
    }

    func deleteTransaction(_ record: IOURecord) throws {
        let id = record.id
        try persistenceService.deleteRecord(record)
        notificationService.cancelReminders(for: id)
    }

    // MARK: - History Filtering & Analytics

    static func filterTransactions(
        _ records: [IOURecord],
        searchText: String,
        filter: RecordFilter,
        sortOption: RecordSortOption,
        selectedPerson: String? = nil,
        startDate: Date? = nil,
        endDate: Date? = nil,
        minimumAmount: Decimal? = nil,
        maximumAmount: Decimal? = nil,
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> [IOURecord] {
        let base = FinanceCalculationService.filterAndSortRecords(
            records,
            searchText: searchText,
            filter: filter,
            sortOption: sortOption,
            referenceDate: referenceDate,
            calendar: calendar
        )

        return base.filter { record in
            if let selectedPerson, !selectedPerson.isEmpty {
                let target = selectedPerson.lowercased()
                if record.personName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() != target {
                    return false
                }
            }
            if let startDate {
                if calendar.startOfDay(for: record.transactionDate) < calendar.startOfDay(for: startDate) {
                    return false
                }
            }
            if let endDate {
                if calendar.startOfDay(for: record.transactionDate) > calendar.startOfDay(for: endDate) {
                    return false
                }
            }
            if let minimumAmount, record.amount < minimumAmount {
                return false
            }
            if let maximumAmount, record.amount > maximumAmount {
                return false
            }
            return true
        }
    }

    static func computeAnalytics(
        records: [IOURecord],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> TransactionAnalyticsSummary {
        let summary = FinanceCalculationService.calculateDashboardSummary(
            from: records,
            referenceDate: referenceDate,
            calendar: calendar
        )
        let dueReport = DueDateMonitoringService.evaluate(
            records: records,
            referenceDate: referenceDate,
            calendar: calendar
        )

        let allRepayments = records.flatMap { record in
            record.repayments.map { ($0, record) }
        }
        let onTimeCount = allRepayments.filter { repayment, record in
            RewardPointsService.isOnTime(
                repaymentDate: repayment.repaymentDate,
                dueDate: record.dueDate,
                calendar: calendar
            )
        }.count
        let onTimePercent = allRepayments.isEmpty
            ? 0
            : (Double(onTimeCount) / Double(allRepayments.count)) * 100.0

        // Build last 6 months trend buckets
        let currentMonthStart = calendar.date(
            from: calendar.dateComponents([.year, .month], from: referenceDate)
        ) ?? referenceDate

        var buckets: [Date: (lent: Decimal, borrowed: Decimal)] = [:]
        var orderedMonths: [Date] = []
        for offset in stride(from: -5, through: 0, by: 1) {
            if let month = calendar.date(byAdding: .month, value: offset, to: currentMonthStart) {
                buckets[month] = (.zero, .zero)
                orderedMonths.append(month)
            }
        }

        for (repayment, record) in allRepayments {
            let monthStart = calendar.date(
                from: calendar.dateComponents([.year, .month], from: repayment.repaymentDate)
            ) ?? repayment.repaymentDate
            guard var entry = buckets[monthStart] else { continue }
            if record.transactionType == .borrowed {
                entry.borrowed += repayment.amount
            } else {
                entry.lent += repayment.amount
            }
            buckets[monthStart] = entry
        }

        let monthFormatter = DateFormatter()
        monthFormatter.locale = Locale(identifier: "en_IN@numbers=latn")
        monthFormatter.dateFormat = "MMM"

        let trends = orderedMonths.map { month in
            let vals = buckets[month] ?? (.zero, .zero)
            let label = monthFormatter.string(from: month)
            return MonthlyTrendPoint(
                id: "\(month.timeIntervalSince1970)",
                monthLabel: label,
                monthStart: month,
                lentRepaid: vals.lent.roundedCurrency,
                borrowedRepaid: vals.borrowed.roundedCurrency
            )
        }

        return TransactionAnalyticsSummary(
            totalLent: summary.totalLent,
            totalBorrowed: summary.totalBorrowed,
            totalRecovered: summary.totalRepaidReceivables,
            totalPayablesRepaid: summary.totalRepaidPayables,
            outstandingReceivables: summary.outstandingReceivables,
            outstandingPayables: summary.outstandingPayables,
            totalOutstandingDebt: (summary.outstandingReceivables + summary.outstandingPayables).roundedCurrency,
            onTimePaymentPercentage: onTimePercent,
            overdueCount: dueReport.overduePayments.count,
            overdueAmount: dueReport.totalOverdueAmount,
            monthlyTrends: trends
        )
    }
}
