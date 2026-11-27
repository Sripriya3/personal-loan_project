import Foundation
import LocalAuthentication

enum BiometricType: Equatable {
    case faceID
    case touchID
    case opticID
    case none

    var displayName: String {
        switch self {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        case .none: return "Biometrics"
        }
    }

    var systemImage: String {
        switch self {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.shield"
        }
    }
}

enum AuthenticationError: LocalizedError, Equatable {
    case biometryNotAvailable
    case biometryNotEnrolled
    case biometryLockout
    case userFallback
    case userCancel
    case authenticationFailed
    case passcodeNotSet
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .biometryNotAvailable:
            return "Biometric authentication is not available on this device. Please use your PIN."
        case .biometryNotEnrolled:
            return "No biometric identity is enrolled on this device. Please use your PIN."
        case .biometryLockout:
            return "Biometrics is locked after multiple failed attempts. Enter your PIN to unlock."
        case .userFallback:
            return "Switched to PIN verification."
        case .userCancel:
            return "Authentication was cancelled. Try again or enter your PIN."
        case .authenticationFailed:
            return "Biometric verification did not match. Please try again or use your PIN."
        case .passcodeNotSet:
            return "Device passcode is not set. Please use your app PIN."
        case .unknown(let message):
            return message
        }
    }
}

protocol AuthenticationServicing {
    func detectBiometricType() -> BiometricType
    func isBiometricAvailable() -> (available: Bool, error: AuthenticationError?)
    func authenticateWithBiometrics(reason: String) async -> Result<Void, AuthenticationError>
}

/// Real LocalAuthentication wrapper supporting Face ID, Touch ID, lockout detection, and fallback error mapping.
final class AuthenticationService: AuthenticationServicing, Sendable {
    func detectBiometricType() -> BiometricType {
        let context = LAContext()
        var error: NSError?
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)

        switch context.biometryType {
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        case .opticID:
            return .opticID
        case .none:
            return .none
        @unknown default:
            return .none
        }
    }

    func isBiometricAvailable() -> (available: Bool, error: AuthenticationError?) {
        let context = LAContext()
        var nsError: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &nsError)
        if canEvaluate {
            return (true, nil)
        }
        return (false, Self.mapLAError(nsError))
    }

    func authenticateWithBiometrics(reason: String) async -> Result<Void, AuthenticationError> {
        let context = LAContext()
        context.localizedFallbackTitle = "Use PIN"
        context.localizedCancelTitle = "Cancel"

        var nsError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &nsError) else {
            return .failure(Self.mapLAError(nsError))
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, evalError in
                if success {
                    continuation.resume(returning: .success(()))
                } else {
                    continuation.resume(returning: .failure(Self.mapLAError(evalError as NSError?)))
                }
            }
        }
    }

    private static func mapLAError(_ error: NSError?) -> AuthenticationError {
        guard let error else {
            return .unknown("Authentication could not be completed.")
        }
        let code = LAError.Code(rawValue: error.code)
        switch code {
        case .biometryNotAvailable:
            return .biometryNotAvailable
        case .biometryNotEnrolled:
            return .biometryNotEnrolled
        case .biometryLockout:
            return .biometryLockout
        case .userFallback:
            return .userFallback
        case .userCancel, .appCancel, .systemCancel:
            return .userCancel
        case .authenticationFailed:
            return .authenticationFailed
        case .passcodeNotSet:
            return .passcodeNotSet
        default:
            return .unknown(error.localizedDescription)
        }
    }
}
