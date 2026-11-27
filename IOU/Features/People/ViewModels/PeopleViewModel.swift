import Foundation
import Observation

/// Manages person-wise debt allocation summaries, filtering, and person creation.
@MainActor
@Observable
final class PeopleViewModel {
    var searchText: String = ""
    var selectedFilter: PersonFilter = .all

    func summaries(from container: DependencyContainer, referenceDate: Date = Date()) -> [PersonFinancialSummary] {
        let all = PeopleManagementService.buildSummaries(
            people: container.people,
            records: container.records,
            referenceDate: referenceDate
        )
        return PeopleManagementService.filterPeople(all, searchText: searchText, filter: selectedFilter)
    }

    func allSummaries(from container: DependencyContainer, referenceDate: Date = Date()) -> [PersonFinancialSummary] {
        PeopleManagementService.buildSummaries(
            people: container.people,
            records: container.records,
            referenceDate: referenceDate
        )
    }

    func count(for filter: PersonFilter, in allSummaries: [PersonFinancialSummary]) -> Int {
        PeopleManagementService.filterPeople(allSummaries, searchText: "", filter: filter).count
    }

    func personSummary(for normalizedName: String, in container: DependencyContainer) -> PersonFinancialSummary? {
        allSummaries(from: container).first { $0.name.lowercased() == normalizedName.lowercased() }
    }
}
