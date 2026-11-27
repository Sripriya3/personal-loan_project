import Foundation
import Observation

enum AppTab: Int, CaseIterable, Identifiable {
    case home = 0
    case people = 1
    case transactions = 2
    case rewards = 3
    case profile = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .people: return "People"
        case .transactions: return "Transactions"
        case .rewards: return "Rewards"
        case .profile: return "Profile"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .people: return "person.2.fill"
        case .transactions: return "list.bullet.rectangle.portrait.fill"
        case .rewards: return "trophy.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

/// Identifies a modal Add Record configuration launched from Quick Actions or People detail.
struct AddRecordSheetContext: Identifiable, Equatable {
    let id = UUID()
    let initialType: TransactionType
    let initialPersonName: String
}

/// Coordinates 5-tab navigation, programmatic deep links, and quick-action sheets.
@MainActor
@Observable
final class AppCoordinator {
    var selectedTab: AppTab = .home
    var homePath: [UUID] = []
    var peoplePath: [String] = [] // Normalized person name keys
    var transactionsPath: [UUID] = []
    var pendingRecordsFilter: RecordFilter?
    var pendingPersonFilter: String?

    var addRecordSheet: AddRecordSheetContext?
    var showQuickRepaymentSheet: Bool = false
    var showAddPersonSheet: Bool = false

    func openRecordDetail(_ id: UUID, from tab: AppTab? = nil) {
        let targetTab = tab ?? selectedTab
        switch targetTab {
        case .home:
            selectedTab = .home
            homePath.append(id)
        case .transactions:
            selectedTab = .transactions
            transactionsPath.append(id)
        case .people, .rewards, .profile:
            selectedTab = .transactions
            transactionsPath = [id]
        }
    }

    func openTransactions(filter: RecordFilter, personName: String? = nil) {
        pendingRecordsFilter = filter
        pendingPersonFilter = personName
        transactionsPath = []
        selectedTab = .transactions
    }

    func openPersonDetail(name: String) {
        let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return }
        selectedTab = .people
        peoplePath = [key]
    }

    func presentAddRecord(type: TransactionType, personName: String = "") {
        addRecordSheet = AddRecordSheetContext(initialType: type, initialPersonName: personName)
    }

    func didCreateRecord(_ recordId: UUID) {
        addRecordSheet = nil
        selectedTab = .transactions
        transactionsPath = [recordId]
    }
}
