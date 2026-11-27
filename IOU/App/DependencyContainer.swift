import Foundation
import Observation

/// Central dependency container managing services and synchronized record state across the app.
@MainActor
@Observable
final class DependencyContainer {
    let persistenceService: PersistenceService
    let keychainService: KeychainServicing
    let authenticationService: AuthenticationServicing
    let notificationService: NotificationServicing

    var records: [IOURecord] = []
    var dataVersion: Int = 0
    var persistenceErrorMessage: String?

    init(
        persistenceService: PersistenceService? = nil,
        keychainService: KeychainServicing = KeychainService(),
        authenticationService: AuthenticationServicing = AuthenticationService(),
        notificationService: NotificationServicing = NotificationService()
    ) {
        if let persistenceService {
            self.persistenceService = persistenceService
        } else {
            do {
                self.persistenceService = try PersistenceService(inMemory: false)
            } catch {
                // Fallback only if disk store initialization fails catastrophically; surface error to UI.
                self.persistenceErrorMessage = "Storage initialization error: \(error.localizedDescription)"
                self.persistenceService = try! PersistenceService(inMemory: true)
            }
        }
        self.keychainService = keychainService
        self.authenticationService = authenticationService
        self.notificationService = notificationService
        refreshRecords()
    }

    func refreshRecords() {
        do {
            records = try persistenceService.fetchAllRecords()
            dataVersion &+= 1
        } catch {
            persistenceErrorMessage = error.localizedDescription
        }
    }

    func record(with id: UUID) -> IOURecord? {
        records.first { $0.id == id }
    }

    var notificationsEnabled: Bool {
        if UserDefaults.standard.object(forKey: AppConstants.StorageKeys.notificationsEnabled) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: AppConstants.StorageKeys.notificationsEnabled)
    }

    func syncNotifications(for record: IOURecord) {
        let enabled = notificationsEnabled
        Task {
            await notificationService.scheduleReminders(for: record, enabled: enabled)
        }
    }

    func cancelNotifications(for recordId: UUID) {
        notificationService.cancelReminders(for: recordId)
    }
}
