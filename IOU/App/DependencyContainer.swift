import Foundation
import Observation

/// Central dependency container managing services and synchronized SwiftData state across the app.
@MainActor
@Observable
final class DependencyContainer {
    let persistenceService: PersistenceService
    let rewardPointsService: RewardPointsService
    let transactionService: TransactionService
    let keychainService: KeychainServicing
    let authenticationService: AuthenticationServicing
    let notificationService: NotificationServicing

    var records: [IOURecord] = []
    var people: [PersonProfile] = []
    var rewardTransactions: [RewardTransaction] = []
    var dataVersion: Int = 0
    var persistenceErrorMessage: String?

    init(
        persistenceService: PersistenceService? = nil,
        keychainService: KeychainServicing = KeychainService(),
        authenticationService: AuthenticationServicing = AuthenticationService(),
        notificationService: NotificationServicing = NotificationService()
    ) {
        let resolvedPersistence: PersistenceService
        if let persistenceService {
            resolvedPersistence = persistenceService
        } else {
            do {
                resolvedPersistence = try PersistenceService(inMemory: false)
            } catch {
                self.persistenceErrorMessage = "Storage initialization error: \(error.localizedDescription)"
                resolvedPersistence = try! PersistenceService(inMemory: true)
            }
        }

        self.persistenceService = resolvedPersistence
        let rewardsService = RewardPointsService(persistenceService: resolvedPersistence)
        self.rewardPointsService = rewardsService
        self.transactionService = TransactionService(
            persistenceService: resolvedPersistence,
            rewardPointsService: rewardsService,
            notificationService: notificationService
        )
        self.keychainService = keychainService
        self.authenticationService = authenticationService
        self.notificationService = notificationService
        refreshRecords()
    }

    func refreshRecords() {
        do {
            records = try persistenceService.fetchAllRecords()
            people = try persistenceService.fetchAllPeople()
            rewardTransactions = try persistenceService.fetchAllRewardTransactions()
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

    func syncDueDateMonitoring() {
        let currentRecords = records
        let enabled = notificationsEnabled
        Task {
            await DueDateMonitoringService.syncDueNotifications(
                records: currentRecords,
                notificationService: notificationService,
                notificationsEnabled: enabled
            )
        }
    }

    func cancelNotifications(for recordId: UUID) {
        notificationService.cancelReminders(for: recordId)
    }
}
