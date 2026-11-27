import Foundation
import Observation

/// Manages search query, multi-dimensional filters, sorting, and live analytics for Transactions.
@MainActor
@Observable
final class RecordsViewModel {
    var searchText: String = ""
    var selectedFilter: RecordFilter = .all
    var selectedSort: RecordSortOption = .newestFirst
    var selectedPerson: String? = nil

    var useDateRangeFilter: Bool = false
    var startDate: Date = Calendar.current.date(byAdding: .month, value: -3, to: Date()) ?? Date()
    var endDate: Date = Date()
    var minimumAmountText: String = ""
    var maximumAmountText: String = ""

    var showAnalyticsSection: Bool = true
    var showAdvancedFiltersSheet: Bool = false

    var hasActiveAdvancedFilters: Bool {
        selectedPerson != nil
            || useDateRangeFilter
            || Decimal.parseAmount(minimumAmountText) != nil
            || Decimal.parseAmount(maximumAmountText) != nil
    }

    func filteredRecords(from records: [IOURecord], referenceDate: Date = Date()) -> [IOURecord] {
        TransactionService.filterTransactions(
            records,
            searchText: searchText,
            filter: selectedFilter,
            sortOption: selectedSort,
            selectedPerson: selectedPerson,
            startDate: useDateRangeFilter ? startDate : nil,
            endDate: useDateRangeFilter ? endDate : nil,
            minimumAmount: Decimal.parseAmount(minimumAmountText),
            maximumAmount: Decimal.parseAmount(maximumAmountText),
            referenceDate: referenceDate
        )
    }

    func analytics(from records: [IOURecord], referenceDate: Date = Date()) -> TransactionAnalyticsSummary {
        TransactionService.computeAnalytics(records: records, referenceDate: referenceDate)
    }

    func count(for filter: RecordFilter, in records: [IOURecord], referenceDate: Date = Date()) -> Int {
        FinanceCalculationService.filterAndSortRecords(
            records,
            searchText: "",
            filter: filter,
            sortOption: .newestFirst,
            referenceDate: referenceDate
        ).count
    }

    func resetFilters() {
        searchText = ""
        selectedFilter = .all
        selectedSort = .newestFirst
        selectedPerson = nil
        useDateRangeFilter = false
        minimumAmountText = ""
        maximumAmountText = ""
    }
}
