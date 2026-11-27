import Foundation
import Observation

/// Coordinates actions on a single IOU record detail screen (edit, add repayment, delete).
@MainActor
@Observable
final class RecordDetailViewModel {
    var showEditSheet: Bool = false
    var showAddRepaymentSheet: Bool = false
    var showDeleteConfirmation: Bool = false
    var errorMessage: String?

    func deleteRecord(_ record: IOURecord, container: DependencyContainer) -> Bool {
        let recordId = record.id
        do {
            try container.persistenceService.deleteRecord(record)
            container.cancelNotifications(for: recordId)
            container.refreshRecords()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
