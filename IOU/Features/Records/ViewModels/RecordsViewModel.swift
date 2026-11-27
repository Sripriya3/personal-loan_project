import Foundation
import Observation

/// Manages search query, status/type filtering, and sorting for the IOU records list.
@MainActor
@Observable
final class RecordsViewModel {
    var searchText: String = ""
    var selectedFilter: RecordFilter = .all
    var selectedSort: RecordSortOption = .newestFirst

    func filteredRecords(from records: [IOURecord], referenceDate: Date = Date()) -> [IOURecord] {
        FinanceCalculationService.filterAndSortRecords(
            records,
            searchText: searchText,
            filter: selectedFilter,
            sortOption: selectedSort,
            referenceDate: referenceDate
        )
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
    }
}
