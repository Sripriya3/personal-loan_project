import Foundation
import Observation
import UserNotifications

/// Manages security preferences, notification permissions, currency, theme, data export, and full data reset.
@MainActor
@Observable
final class SettingsViewModel {
    var biometricType: BiometricType = .none
    var biometricsAvailable: Bool = false
    var biometricAvailabilityMessage: String?
    var notificationAuthStatus: UNAuthorizationStatus = .notDetermined

    var showChangePinSheet: Bool = false
    var showDeleteAllConfirmation: Bool = false
    var showPrivacyInfo: Bool = false
    var showAppInfo: Bool = false

    var exportedFileURL: URL?
    var showShareSheet: Bool = false
    var alertTitle: String?
    var alertMessage: String?

    func loadStatus(container: DependencyContainer) async {
        biometricType = container.authenticationService.detectBiometricType()
        let availability = container.authenticationService.isBiometricAvailable()
        biometricsAvailable = availability.available
        biometricAvailabilityMessage = availability.error?.errorDescription
        notificationAuthStatus = await container.notificationService.authorizationStatus()
    }

    func handleNotificationsToggle(enabled: Bool, container: DependencyContainer) async {
        UserDefaults.standard.set(enabled, forKey: AppConstants.StorageKeys.notificationsEnabled)
        if enabled {
            let granted = await container.notificationService.requestAuthorization()
            notificationAuthStatus = await container.notificationService.authorizationStatus()
            if granted {
                await container.notificationService.rescheduleAll(records: container.records, enabled: true)
            } else {
                alertTitle = "Notifications Disabled"
                alertMessage = "Please enable notifications for IOU in iOS Settings to receive due date reminders."
            }
        } else {
            container.notificationService.cancelAllReminders()
        }
    }

    func exportJSON(records: [IOURecord]) {
        do {
            exportedFileURL = try DataExporter.exportJSON(records: records)
            showShareSheet = true
        } catch {
            alertTitle = "Export Failed"
            alertMessage = error.localizedDescription
        }
    }

    func exportCSV(records: [IOURecord]) {
        do {
            exportedFileURL = try DataExporter.exportCSV(records: records)
            showShareSheet = true
        } catch {
            alertTitle = "Export Failed"
            alertMessage = error.localizedDescription
        }
    }

    func deleteAllRecords(container: DependencyContainer) {
        do {
            try container.persistenceService.deleteAllRecords()
            container.notificationService.cancelAllReminders()
            container.refreshRecords()
            alertTitle = "All Records Deleted"
            alertMessage = "Your local ledger has been cleared."
        } catch {
            alertTitle = "Delete Failed"
            alertMessage = error.localizedDescription
        }
    }
}
