import SwiftUI

/// Modal flow for creating or updating the Keychain-backed recovery PIN from Settings.
struct PinSetupView: View {
    @Environment(\.dismiss) private var dismiss
    let keychainService: KeychainServicing
    var onCompleted: (() -> Void)? = nil

    enum Step {
        case verifyCurrent
        case enterNew
        case confirmNew
    }

    @State private var step: Step = .enterNew
    @State private var currentPIN = ""
    @State private var newPIN = ""
    @State private var confirmPIN = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(stepTitle)
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        Text("Your PIN is salted and hashed with SHA-256 before being stored in the iOS Keychain.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(.vertical, 4)

                    SecureField("Enter \(AppConstants.pinLength)-digit PIN", text: activeBinding)
                        .keyboardType(.numberPad)
                        .font(.title3.monospacedDigit())
                        .onChange(of: activeBinding.wrappedValue) { _, newValue in
                            let filtered = String(newValue.filter(\.isNumber).prefix(AppConstants.pinLength))
                            if filtered != newValue {
                                activeBinding.wrappedValue = filtered
                            }
                            errorMessage = nil
                        }
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.danger)
                    }
                }

                Section {
                    Button(actionTitle) {
                        handleAdvance()
                    }
                    .frame(maxWidth: .infinity)
                    .font(.headline)
                    .disabled(activeBinding.wrappedValue.count != AppConstants.pinLength)
                }
            }
            .navigationTitle("Manage PIN")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                step = keychainService.hasPIN() ? .verifyCurrent : .enterNew
            }
        }
    }

    private var activeBinding: Binding<String> {
        switch step {
        case .verifyCurrent:
            return $currentPIN
        case .enterNew:
            return $newPIN
        case .confirmNew:
            return $confirmPIN
        }
    }

    private var stepTitle: String {
        switch step {
        case .verifyCurrent: return "Enter Current PIN"
        case .enterNew: return "Enter New \(AppConstants.pinLength)-Digit PIN"
        case .confirmNew: return "Confirm New PIN"
        }
    }

    private var actionTitle: String {
        switch step {
        case .verifyCurrent, .enterNew: return "Continue"
        case .confirmNew: return "Save PIN"
        }
    }

    private func handleAdvance() {
        switch step {
        case .verifyCurrent:
            do {
                if try keychainService.verifyPIN(currentPIN) {
                    errorMessage = nil
                    step = .enterNew
                } else {
                    currentPIN = ""
                    errorMessage = "Current PIN is incorrect."
                }
            } catch {
                errorMessage = error.localizedDescription
            }

        case .enterNew:
            guard newPIN.count == AppConstants.pinLength else {
                errorMessage = "PIN must be \(AppConstants.pinLength) digits."
                return
            }
            errorMessage = nil
            step = .confirmNew

        case .confirmNew:
            guard confirmPIN == newPIN else {
                confirmPIN = ""
                errorMessage = "PINs did not match. Try again."
                return
            }
            do {
                try keychainService.savePIN(newPIN)
                onCompleted?()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
