import Foundation
import Observation
import SwiftUI

/// Manages Face ID / Touch ID authentication, Keychain PIN fallback, lockout handling, and lifecycle locking.
@MainActor
@Observable
final class AuthenticationViewModel {
    private let authService: AuthenticationServicing
    private let keychainService: KeychainServicing

    var isUnlocked: Bool = false
    var hasDismissedFrontPage: Bool = false
    var isPrivacyShieldVisible: Bool = false
    var needsInitialPinSetup: Bool = false

    var enteredPIN: String = ""
    var firstSetupPIN: String = ""
    var isConfirmingSetupPIN: Bool = false

    var biometricType: BiometricType = .none
    var biometricsAvailable: Bool = false
    var showPINPad: Bool = false
    var isAuthenticatingBiometrics: Bool = false

    var errorMessage: String?
    var statusMessage: String?
    var failedAttempts: Int = 0
    var pinShakeTrigger: Int = 0
    var lockoutUntil: Date?

    private var hasAttemptedAutoBiometricsForCurrentLock = false

    init(
        authService: AuthenticationServicing,
        keychainService: KeychainServicing
    ) {
        self.authService = authService
        self.keychainService = keychainService
        refreshState()
    }

    var appLockEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: AppConstants.StorageKeys.appLockEnabled) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: AppConstants.StorageKeys.appLockEnabled)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: AppConstants.StorageKeys.appLockEnabled)
        }
    }

    var biometricsEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: AppConstants.StorageKeys.biometricsEnabled) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: AppConstants.StorageKeys.biometricsEnabled)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: AppConstants.StorageKeys.biometricsEnabled)
        }
    }

    var isLockedOutFromPIN: Bool {
        guard let lockoutUntil else { return false }
        return Date() < lockoutUntil
    }

    var remainingLockoutSeconds: Int {
        guard let lockoutUntil else { return 0 }
        return max(0, Int(ceil(lockoutUntil.timeIntervalSinceNow)))
    }

    func refreshState() {
        biometricType = authService.detectBiometricType()
        let availability = authService.isBiometricAvailable()
        biometricsAvailable = availability.available
        needsInitialPinSetup = !keychainService.hasPIN()

        if needsInitialPinSetup {
            isUnlocked = false
            showPINPad = true
        } else if !appLockEnabled {
            showPINPad = false
        } else if !biometricsEnabled || !biometricsAvailable {
            showPINPad = true
        }
    }

    func proceedFromFrontPage() {
        hasDismissedFrontPage = true
        refreshState()
        if !appLockEnabled && !needsInitialPinSetup {
            isUnlocked = true
        }
    }

    func returnToFrontPage() {
        guard !isUnlocked else { return }
        enteredPIN = ""
        errorMessage = nil
        hasAttemptedAutoBiometricsForCurrentLock = false
        hasDismissedFrontPage = false
    }

    func triggerInitialBiometricsIfNeeded() async {
        refreshState()
        guard hasDismissedFrontPage, !isUnlocked, !needsInitialPinSetup, appLockEnabled else { return }
        guard biometricsEnabled, biometricsAvailable else {
            showPINPad = true
            return
        }
        guard !hasAttemptedAutoBiometricsForCurrentLock else { return }
        hasAttemptedAutoBiometricsForCurrentLock = true
        await authenticateWithBiometrics()
    }

    func authenticateWithBiometrics() async {
        guard !isAuthenticatingBiometrics else { return }
        refreshState()

        guard biometricsAvailable else {
            showPINPad = true
            errorMessage = AuthenticationError.biometryNotAvailable.errorDescription
            return
        }

        isAuthenticatingBiometrics = true
        errorMessage = nil

        let reason = "Unlock IOU to view your personal loan and debt records."
        let result = await authService.authenticateWithBiometrics(reason: reason)
        isAuthenticatingBiometrics = false

        switch result {
        case .success:
            unlockSession()
        case .failure(let error):
            showPINPad = true
            errorMessage = error.errorDescription
        }
    }

    func appendDigit(_ digit: String) {
        guard digit.count == 1, digit.allSatisfy(\.isNumber) else { return }
        guard !isLockedOutFromPIN else {
            errorMessage = "Too many failed attempts. Wait \(remainingLockoutSeconds)s."
            return
        }

        errorMessage = nil

        guard enteredPIN.count < AppConstants.pinLength else { return }
        enteredPIN.append(digit)

        if enteredPIN.count == AppConstants.pinLength {
            if needsInitialPinSetup {
                handleInitialPINEntryCompleted()
            } else {
                verifyEnteredPIN()
            }
        }
    }

    func deleteLastDigit() {
        guard !enteredPIN.isEmpty else { return }
        enteredPIN.removeLast()
        errorMessage = nil
    }

    func resetInitialPINSetup() {
        firstSetupPIN = ""
        enteredPIN = ""
        isConfirmingSetupPIN = false
        errorMessage = nil
        statusMessage = nil
    }

    func lockApp() {
        guard appLockEnabled, keychainService.hasPIN() else { return }
        isUnlocked = false
        enteredPIN = ""
        errorMessage = nil
        hasAttemptedAutoBiometricsForCurrentLock = false
        showPINPad = !(biometricsEnabled && biometricsAvailable)
    }

    func handleScenePhaseChange(from oldPhase: ScenePhase, to newPhase: ScenePhase) {
        switch newPhase {
        case .background:
            isPrivacyShieldVisible = true
            if appLockEnabled && !needsInitialPinSetup {
                isUnlocked = false
                enteredPIN = ""
                errorMessage = nil
                hasAttemptedAutoBiometricsForCurrentLock = false
            }
        case .inactive:
            isPrivacyShieldVisible = true
        case .active:
            isPrivacyShieldVisible = false
            if hasDismissedFrontPage && !isUnlocked && appLockEnabled && !needsInitialPinSetup {
                Task {
                    await triggerInitialBiometricsIfNeeded()
                }
            }
        @unknown default:
            break
        }
    }

    // MARK: - Private Helpers

    private func handleInitialPINEntryCompleted() {
        if !isConfirmingSetupPIN {
            firstSetupPIN = enteredPIN
            enteredPIN = ""
            isConfirmingSetupPIN = true
            statusMessage = "Confirm your \(AppConstants.pinLength)-digit PIN"
        } else {
            if enteredPIN == firstSetupPIN {
                do {
                    try keychainService.savePIN(enteredPIN)
                    needsInitialPinSetup = false
                    firstSetupPIN = ""
                    isConfirmingSetupPIN = false
                    statusMessage = nil
                    unlockSession()
                } catch {
                    errorMessage = error.localizedDescription
                    resetInitialPINSetup()
                }
            } else {
                pinShakeTrigger += 1
                errorMessage = "PINs did not match. Please try again."
                resetInitialPINSetup()
            }
        }
    }

    private func verifyEnteredPIN() {
        do {
            let isValid = try keychainService.verifyPIN(enteredPIN)
            if isValid {
                unlockSession()
            } else {
                failedAttempts += 1
                pinShakeTrigger += 1
                enteredPIN = ""
                if failedAttempts >= 5 {
                    lockoutUntil = Date().addingTimeInterval(15)
                    errorMessage = "Too many incorrect attempts. Try again in 15 seconds."
                } else {
                    errorMessage = "Incorrect PIN. Please try again."
                }
            }
        } catch {
            enteredPIN = ""
            errorMessage = error.localizedDescription
        }
    }

    private func unlockSession() {
        enteredPIN = ""
        errorMessage = nil
        statusMessage = nil
        failedAttempts = 0
        lockoutUntil = nil
        hasAttemptedAutoBiometricsForCurrentLock = false
        isUnlocked = true
    }
}
