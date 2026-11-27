import Foundation
import Observation

enum AppTab: Int, CaseIterable, Identifiable {
    case dashboard = 0
    case records = 1
    case add = 2
    case settings = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .records: return "Records"
        case .add: return "Add"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .dashboard: return "chart.line.uptrend.xyaxis"
        case .records: return "list.bullet.rectangle.portrait"
        case .add: return "plus.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

/// Coordinates top-level tab navigation and programmatic deep-links between Dashboard, Records, and Details.
@MainActor
@Observable
final class AppCoordinator {
    var selectedTab: AppTab = .dashboard
    var dashboardPath: [UUID] = []
    var recordsPath: [UUID] = []
    var pendingRecordsFilter: RecordFilter?

    func openRecordDetail(_ id: UUID, from tab: AppTab? = nil) {
        let targetTab = tab ?? selectedTab
        switch targetTab {
        case .dashboard:
            selectedTab = .dashboard
            dashboardPath.append(id)
        case .records:
            selectedTab = .records
            recordsPath.append(id)
        case .add, .settings:
            selectedTab = .records
            recordsPath = [id]
        }
    }

    func openRecords(filter: RecordFilter) {
        pendingRecordsFilter = filter
        recordsPath = []
        selectedTab = .records
    }

    func didCreateRecord(_ recordId: UUID) {
        selectedTab = .records
        recordsPath = [recordId]
    }
}
