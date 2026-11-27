import Foundation

/// Aggregated financial profile for a single person across all of their loans and repayments.
struct PersonFinancialSummary: Identifiable, Equatable {
    let id: UUID
    let name: String
    let initials: String
    let avatarColorHex: String
    let contactNote: String
    let totalBorrowed: Decimal
    let totalLent: Decimal
    let amountRepaid: Decimal
    let outstandingReceivables: Decimal
    let outstandingPayables: Decimal
    let remainingNetBalance: Decimal
    let activeLoanCount: Int
    let overdueCount: Int
    let settledLoanCount: Int
    let nextDueDate: Date?
    let records: [IOURecord]
    let paymentHistory: [Repayment]

    var owesMe: Bool {
        outstandingReceivables > outstandingPayables
    }

    var iOwe: Bool {
        outstandingPayables > outstandingReceivables
    }

    var isFullySettled: Bool {
        !records.isEmpty && activeLoanCount == 0
    }
}

/// Computes person-wise debt allocations, filters, and manages PersonProfile persistence.
enum PeopleManagementService {
    static func buildSummaries(
        people: [PersonProfile],
        records: [IOURecord],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> [PersonFinancialSummary] {
        var groupedRecords: [String: [IOURecord]] = [:]
        for record in records {
            let key = record.personName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty else { continue }
            groupedRecords[key, default: []].append(record)
        }

        var profileByKey: [String: PersonProfile] = [:]
        for person in people {
            profileByKey[person.normalizedName] = person
        }

        let allKeys = Set(groupedRecords.keys).union(profileByKey.keys)
        let palette = AppConstants.avatarPaletteHex

        let summaries: [PersonFinancialSummary] = allKeys.map { key in
            let profile = profileByKey[key]
            let personRecords = (groupedRecords[key] ?? []).sorted { $0.transactionDate > $1.transactionDate }
            let displayName = profile?.name ?? personRecords.first?.personName ?? "Unknown"

            var totalBorrowed: Decimal = .zero
            var totalLent: Decimal = .zero
            var amountRepaid: Decimal = .zero
            var outstandingReceivables: Decimal = .zero
            var outstandingPayables: Decimal = .zero
            var activeLoans = 0
            var overdueLoans = 0
            var settledLoans = 0
            var upcomingDates: [Date] = []
            var allRepayments: [Repayment] = []

            for record in personRecords {
                amountRepaid += record.totalRepaid
                allRepayments.append(contentsOf: record.repayments)

                switch record.transactionType {
                case .lent, .splitBill:
                    totalLent += record.amount
                    outstandingReceivables += record.outstandingAmount
                case .borrowed:
                    totalBorrowed += record.amount
                    outstandingPayables += record.outstandingAmount
                }

                if record.settlementStatus == .settled {
                    settledLoans += 1
                } else {
                    activeLoans += 1
                    upcomingDates.append(record.dueDate)
                }

                if record.isOverdue(relativeTo: referenceDate, calendar: calendar) {
                    overdueLoans += 1
                }
            }

            allRepayments.sort { $0.repaymentDate > $1.repaymentDate }
            let nextDueDate = upcomingDates.sorted().first
            let netRemaining = (outstandingReceivables - outstandingPayables).roundedCurrency

            let initials = profile?.initials ?? makeInitials(from: displayName)
            let colorHex = profile?.avatarColorHex ?? palette[abs(key.hashValue) % palette.count]

            return PersonFinancialSummary(
                id: profile?.id ?? UUID(),
                name: displayName,
                initials: initials,
                avatarColorHex: colorHex,
                contactNote: profile?.contactNote ?? "",
                totalBorrowed: totalBorrowed.roundedCurrency,
                totalLent: totalLent.roundedCurrency,
                amountRepaid: amountRepaid.roundedCurrency,
                outstandingReceivables: outstandingReceivables.roundedCurrency,
                outstandingPayables: outstandingPayables.roundedCurrency,
                remainingNetBalance: netRemaining,
                activeLoanCount: activeLoans,
                overdueCount: overdueLoans,
                settledLoanCount: settledLoans,
                nextDueDate: nextDueDate,
                records: personRecords,
                paymentHistory: allRepayments
            )
        }

        return summaries.sorted { lhs, rhs in
            if lhs.overdueCount != rhs.overdueCount {
                return lhs.overdueCount > rhs.overdueCount
            }
            let lhsAbs = abs(NSDecimalNumber(decimal: lhs.remainingNetBalance).doubleValue)
            let rhsAbs = abs(NSDecimalNumber(decimal: rhs.remainingNetBalance).doubleValue)
            if lhsAbs != rhsAbs {
                return lhsAbs > rhsAbs
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    static func filterPeople(
        _ summaries: [PersonFinancialSummary],
        searchText: String,
        filter: PersonFilter
    ) -> [PersonFinancialSummary] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return summaries.filter { person in
            let matchesSearch = query.isEmpty || person.name.lowercased().contains(query)

            let matchesFilter: Bool
            switch filter {
            case .all:
                matchesFilter = true
            case .owesMe:
                matchesFilter = person.outstandingReceivables > .zero
            case .iOwe:
                matchesFilter = person.outstandingPayables > .zero
            case .overdue:
                matchesFilter = person.overdueCount > 0
            case .settled:
                matchesFilter = person.isFullySettled
            }

            return matchesSearch && matchesFilter
        }
    }

    private static func makeInitials(from name: String) -> String {
        let parts = name.split(whereSeparator: { $0.isWhitespace }).prefix(2)
        let letters = parts.compactMap { $0.first.map { String($0).uppercased() } }.joined()
        return letters.isEmpty ? "?" : letters
    }
}
