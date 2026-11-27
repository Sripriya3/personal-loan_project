import SwiftUI
import UIKit
import UserNotifications

/// Application settings covering security, notifications, currency, theme, export, and data reset.
struct SettingsView: View {
    @Environment(DependencyContainer.self) private var container
    @Environment(AuthenticationViewModel.self) private var authViewModel
    @Environment(\.openURL) private var openURL

    @AppStorage(AppConstants.StorageKeys.selectedCurrencyCode)
    private var selectedCurrencyCode: String = SupportedCurrency.inr.rawValue

    @AppStorage(AppConstants.StorageKeys.selectedTheme)
    private var selectedThemeRaw: String = AppThemePreference.system.rawValue

    @AppStorage(AppConstants.StorageKeys.biometricsEnabled)
    private var biometricsEnabled: Bool = true

    @AppStorage(AppConstants.StorageKeys.appLockEnabled)
    private var appLockEnabled: Bool = true

    @AppStorage(AppConstants.StorageKeys.notificationsEnabled)
    private var notificationsEnabled: Bool = true

    @State private var viewModel = SettingsViewModel()

    var body: some View {
        Form {
            // Security Section
            Section("Security & Privacy") {
                Toggle("Require Authentication on Launch", isOn: $appLockEnabled)

                if viewModel.biometricsAvailable {
                    Toggle(isOn: $biometricsEnabled) {
                        Label("Unlock with \(viewModel.biometricType.displayName)", systemImage: viewModel.biometricType.systemImage)
                    }
                    .disabled(!appLockEnabled)
                } else {
                    HStack {
                        Label("Biometrics", systemImage: "faceid")
                        Spacer()
                        Text("Unavailable")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Button {
                    viewModel.showChangePinSheet = true
                } label: {
                    Label(
                        container.keychainService.hasPIN() ? "Change Passcode PIN" : "Set Passcode PIN",
                        systemImage: "key.fill"
                    )
                }

                if appLockEnabled && container.keychainService.hasPIN() {
                    Button {
                        authViewModel.lockApp()
                    } label: {
                        Label("Lock App Now", systemImage: "lock.fill")
                    }
                }
            }

            // Notifications Section
            Section {
                Toggle(isOn: Binding(
                    get: { notificationsEnabled },
                    set: { newValue in
                        notificationsEnabled = newValue
                        Task {
                            await viewModel.handleNotificationsToggle(enabled: newValue, container: container)
                        }
                    }
                )) {
                    Label("Due Date & Overdue Reminders", systemImage: "bell.badge.fill")
                }

                HStack {
                    Text("Permission Status")
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    Text(permissionStatusText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(permissionStatusColor)
                }

                if viewModel.notificationAuthStatus == .denied {
                    Button("Open iOS Notification Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                    .font(.subheadline)
                }
            } header: {
                Text("Notifications")
            }

            // Preferences Section
            Section("Appearance & Currency") {
                Picker("Currency", selection: $selectedCurrencyCode) {
                    ForEach(SupportedCurrency.allCases) { currency in
                        Text(currency.displayName).tag(currency.rawValue)
                    }
                }

                HStack {
                    Text("Sample Formatting")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    CurrencyText(
                        amount: Decimal(string: "125000.50") ?? 125000,
                        font: .caption.weight(.semibold),
                        color: AppTheme.primaryBlue
                    )
                }

                Picker("Theme", selection: $selectedThemeRaw) {
                    ForEach(AppThemePreference.allCases) { theme in
                        Text(theme.rawValue).tag(theme.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }

            // Data Export & Management
            Section("Data Management") {
                Button {
                    viewModel.exportJSON(records: container.records)
                } label: {
                    Label("Export Records as JSON", systemImage: "curlybraces")
                }
                .disabled(container.records.isEmpty)

                Button {
                    viewModel.exportCSV(records: container.records)
                } label: {
                    Label("Export Records as CSV", systemImage: "tablecells")
                }
                .disabled(container.records.isEmpty)

                Button(role: .destructive) {
                    viewModel.showDeleteAllConfirmation = true
                } label: {
                    Label("Delete All Records", systemImage: "trash.fill")
                }
                .disabled(container.records.isEmpty)
            }

            // About Section
            Section("About") {
                NavigationLink {
                    PrivacyInfoView()
                } label: {
                    Label("Privacy & Security", systemImage: "hand.raised.fill")
                }

                NavigationLink {
                    AppInfoView()
                } label: {
                    Label("App Information", systemImage: "info.circle.fill")
                }
            }
        }
        .navigationTitle("Settings")
        .task {
            await viewModel.loadStatus(container: container)
        }
        .sheet(isPresented: $viewModel.showChangePinSheet) {
            PinSetupView(keychainService: container.keychainService) {
                viewModel.alertTitle = "PIN Updated"
                viewModel.alertMessage = "Your security PIN has been updated in the Keychain."
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let url = viewModel.exportedFileURL {
                ShareSheet(items: [url])
            }
        }
        .confirmationDialog(
            "Delete All Records?",
            isPresented: $viewModel.showDeleteAllConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete All (\(container.records.count) Records)", role: .destructive) {
                viewModel.deleteAllRecords(container: container)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes every IOU transaction, repayment history, and pending reminder on this device.")
        }
        .alert(
            viewModel.alertTitle ?? "Notice",
            isPresented: Binding(
                get: { viewModel.alertMessage != nil },
                set: { if !$0 { viewModel.alertMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    private var permissionStatusText: String {
        switch viewModel.notificationAuthStatus {
        case .authorized, .provisional, .ephemeral:
            return "Allowed"
        case .denied:
            return "Denied"
        case .notDetermined:
            return "Not Requested"
        @unknown default:
            return "Unknown"
        }
    }

    private var permissionStatusColor: Color {
        switch viewModel.notificationAuthStatus {
        case .authorized, .provisional, .ephemeral:
            return AppTheme.mint
        case .denied:
            return AppTheme.danger
        case .notDetermined:
            return AppTheme.warning
        @unknown default:
            return AppTheme.textSecondary
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
