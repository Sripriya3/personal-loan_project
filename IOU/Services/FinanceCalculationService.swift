import Foundation

/// Represents a recent repayment or settlement event shown on the Dashboard.
struct SettlementActivityItem: Identifiable, Equatable {
    let id: UUID
    let recordId: UUID
    let personName: String
    let transactionType: TransactionType
    let amount: Decimal
    let date: Date
    let resultedInFullSettlement: Bool
    let notes: String
}

/// Aggregated real-time financial summary computed dynamically from SwiftData records.
struct DashboardSummary: Equatable {
    let totalLent: Decimal
    let totalBorrowed: Decimal
    let totalSplitBill: Decimal
    let outstandingReceivables: Decimal
    let outstandingPayables: Decimal
    let totalOutstandingBalance: Decimal
    let netPosition: Decimal
    let totalRepaidReceivables: Decimal
    let totalRepaidPayables: Decimal
    let activeIOUCount: Int
    let settledIOUCount: Int
    let overdueCount: Int
    let totalRecordCount: Int
    let overallRepaymentProgress: Double
    let recentActivity: [SettlementActivityItem]
}

/// Stateless financial engine responsible for Decimal metrics, search/filter/sort, and input validation.
enum FinanceCalculationService {

    // MARK: - Dashboard Metrics

    static func calculateDashboardSummary(
        from records: [IOURecord],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> DashboardSummary {
        var totalLent: Decimal = .zero
        var totalBorrowed: Decimal = .zero
        var totalSplitBill: Decimal = .zero
        var outstandingReceivables: Decimal = .zero
        var outstandingPayables: Decimal = .zero
        var totalRepaidReceivables: Decimal = .zero
        var totalRepaidPayables: Decimal = .zero
        var activeCount = 0
        var settledCount = 0
        var overdueCount = 0

        var activityItems: [SettlementActivityItem] = []

        for record in records {
            switch record.transactionType {
            case .lent:
                totalLent += record.amount
                outstandingReceivables += record.outstandingAmount
                totalRepaidReceivables += record.totalRepaid
            case .splitBill:
                totalSplitBill += record.amount
                totalLent += record.amount
                outstandingReceivables += record.outstandingAmount
                totalRepaidReceivables += record.totalRepaid
            case .borrowed:
                totalBorrowed += record.amount
                outstandingPayables += record.outstandingAmount
                totalRepaidPayables += record.totalRepaid
            }

            if record.settlementStatus == .settled {
                settledCount += 1
            } else {
                activeCount += 1
            }

            if record.isOverdue(relativeTo: referenceDate, calendar: calendar) {
                overdueCount += 1
            }

            let sortedRepayments = record.repayments.sorted {
                if $0.repaymentDate != $1.repaymentDate {
                    return $0.repaymentDate < $1.repaymentDate
                }
                return $0.createdAt < $1.createdAt
            }

            var runningPaid: Decimal = .zero
            for repayment in sortedRepayments {
                runningPaid += repayment.amount
                let settledHere = record.amount > .zero && runningPaid >= record.amount
                activityItems.append(
                    SettlementActivityItem(
                        id: repayment.id,
                        recordId: record.id,
                        personName: record.personName,
                        transactionType: record.transactionType,
                        amount: repayment.amount,
                        date: repayment.repaymentDate,
                        resultedInFullSettlement: settledHere,
                        notes: repayment.notes
                    )
                )
            }
        }

        let totalPrincipal = totalLent + totalBorrowed
        let totalRepaidAll = totalRepaidReceivables + totalRepaidPayables
        let overallProgress: Double
        if totalPrincipal > .zero {
            let paidDouble = NSDecimalNumber(decimal: totalRepaidAll).doubleValue
            let totalDouble = NSDecimalNumber(decimal: totalPrincipal).doubleValue
            overallProgress = totalDouble > 0 ? min(max(paidDouble / totalDouble, 0), 1) : 0
        } else {
            overallProgress = 0
        }

        let recentActivity = activityItems
            .sorted { $0.date > $1.date }
            .prefix(6)
            .map { $0 }

        return DashboardSummary(
            totalLent: totalLent.roundedCurrency,
            totalBorrowed: totalBorrowed.roundedCurrency,
            totalSplitBill: totalSplitBill.roundedCurrency,
            outstandingReceivables: outstandingReceivables.roundedCurrency,
            outstandingPayables: outstandingPayables.roundedCurrency,
            totalOutstandingBalance: (outstandingReceivables + outstandingPayables).roundedCurrency,
            netPosition: (outstandingReceivables - outstandingPayables).roundedCurrency,
            totalRepaidReceivables: totalRepaidReceivables.roundedCurrency,
            totalRepaidPayables: totalRepaidPayables.roundedCurrency,
            activeIOUCount: activeCount,
            settledIOUCount: settledCount,
            overdueCount: overdueCount,
            totalRecordCount: records.count,
            overallRepaymentProgress: overallProgress,
            recentActivity: recentActivity
        )
    }

    // MARK: - Search, Filter & Sort

    static func filterAndSortRecords(
        _ records: [IOURecord],
        searchText: String,
        filter: RecordFilter,
        sortOption: RecordSortOption,
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> [IOURecord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = records.filter { record in
            let matchesSearch: Bool
            if query.isEmpty {
                matchesSearch = true
            } else {
                matchesSearch = record.personName.lowercased().contains(query)
                    || record.recordDescription.lowercased().contains(query)
                    || record.category.lowercased().contains(query)
            }

            let status = record.paymentStatus(relativeTo: referenceDate, calendar: calendar)
            let matchesFilter: Bool
            switch filter {
            case .all:
                matchesFilter = true
            case .lent:
                matchesFilter = record.transactionType == .lent
            case .borrowed:
                matchesFilter = record.transactionType == .borrowed
            case .splitBill:
                matchesFilter = record.transactionType == .splitBill
            case .upcoming:
                matchesFilter = status == .upcoming
            case .dueToday:
                matchesFilter = status == .dueToday
            case .partiallyPaid:
                matchesFilter = record.settlementStatus == .partiallyPaid
            case .settled:
                matchesFilter = record.settlementStatus == .settled
            case .overdue:
                matchesFilter = record.isOverdue(relativeTo: referenceDate, calendar: calendar)
            }

            return matchesSearch && matchesFilter
        }

        return filtered.sorted { lhs, rhs in
            switch sortOption {
            case .newestFirst:
                if lhs.transactionDate != rhs.transactionDate {
                    return lhs.transactionDate > rhs.transactionDate
                }
                return lhs.createdAt > rhs.createdAt
            case .oldestFirst:
                if lhs.transactionDate != rhs.transactionDate {
                    return lhs.transactionDate < rhs.transactionDate
                }
                return lhs.createdAt < rhs.createdAt
            case .highestAmount:
                if lhs.amount != rhs.amount {
                    return lhs.amount > rhs.amount
                }
                return lhs.createdAt > rhs.createdAt
            case .lowestAmount:
                if lhs.amount != rhs.amount {
                    return lhs.amount < rhs.amount
                }
                return lhs.createdAt > rhs.createdAt
            case .dueDate:
                if lhs.dueDate != rhs.dueDate {
                    return lhs.dueDate < rhs.dueDate
                }
                return lhs.createdAt > rhs.createdAt
            }
        }
    }

    // MARK: - Validation

    static func validateRecordInput(
        personName: String,
        amount: Decimal?,
        transactionDate: Date,
        dueDate: Date,
        minimumAmount: Decimal? = nil,
        calendar: Calendar = .current
    ) -> String? {
        let trimmedName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            return "Please enter the person's name."
        }

        guard let amount else {
            return "Please enter a valid amount."
        }

        if amount <= .zero {
            return "Amount must be greater than zero."
        }

        if let minimumAmount, amount.roundedCurrency < minimumAmount.roundedCurrency {
            return "Amount cannot be less than the already repaid total (\(minimumAmount.formattedCurrency()))."
        }

        let txDay = calendar.startOfDay(for: transactionDate)
        let dueDay = calendar.startOfDay(for: dueDate)
        if dueDay < txDay {
            return "Due date cannot precede the transaction date."
        }

        return nil
    }

    static func validateRepaymentInput(
        amount: Decimal?,
        outstandingAmount: Decimal
    ) -> String? {
        guard let amount else {
            return "Please enter a valid repayment amount."
        }

        if amount <= .zero {
            return "Repayment amount must be greater than zero."
        }

        if amount.roundedCurrency > outstandingAmount.roundedCurrency {
            return "Repayment cannot exceed the outstanding balance of \(outstandingAmount.formattedCurrency())."
        }

        return nil
    }
}
