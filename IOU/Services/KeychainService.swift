import CryptoKit
import Foundation
import Security

protocol KeychainServicing {
    func savePIN(_ pin: String) throws
    func verifyPIN(_ pin: String) throws -> Bool
    func hasPIN() -> Bool
    func deletePIN() throws
}

enum KeychainError: LocalizedError, Equatable {
    case invalidPINFormat
    case randomGenerationFailed
    case unexpectedStatus(OSStatus)
    case encodingError

    var errorDescription: String? {
        switch self {
        case .invalidPINFormat:
            return "PIN must contain \(AppConstants.pinLength) digits."
        case .randomGenerationFailed:
            return "Unable to generate cryptographic salt."
        case .unexpectedStatus(let status):
            return "Keychain error (status \(status))."
        case .encodingError:
            return "Failed to encode security data."
        }
    }
}

/// Securely stores and verifies PIN credentials in the iOS Keychain using a random salt and SHA-256 hash.
final class KeychainService: KeychainServicing {
    private let service: String

    init(service: String = AppConstants.Keychain.service) {
        self.service = service
    }

    func savePIN(_ pin: String) throws {
        guard pin.count == AppConstants.pinLength, pin.allSatisfy(\.isNumber) else {
            throw KeychainError.invalidPINFormat
        }

        let salt = try generateSalt(byteCount: 16)
        let hash = try hashPIN(pin, salt: salt)

        try storeData(salt, account: AppConstants.Keychain.pinSaltAccount)
        try storeData(hash, account: AppConstants.Keychain.pinHashAccount)
    }

    func verifyPIN(_ pin: String) throws -> Bool {
        guard pin.count == AppConstants.pinLength, pin.allSatisfy(\.isNumber) else {
            return false
        }
        guard
            let salt = try loadData(account: AppConstants.Keychain.pinSaltAccount),
            let storedHash = try loadData(account: AppConstants.Keychain.pinHashAccount)
        else {
            return false
        }

        let candidateHash = try hashPIN(pin, salt: salt)
        return constantTimeEqual(candidateHash, storedHash)
    }

    func hasPIN() -> Bool {
        let salt = try? loadData(account: AppConstants.Keychain.pinSaltAccount)
        let hash = try? loadData(account: AppConstants.Keychain.pinHashAccount)
        return salt != nil && hash != nil
    }

    func deletePIN() throws {
        try deleteItem(account: AppConstants.Keychain.pinSaltAccount)
        try deleteItem(account: AppConstants.Keychain.pinHashAccount)
    }

    // MARK: - Hashing

    private func generateSalt(byteCount: Int) throws -> Data {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        let status = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        guard status == errSecSuccess else {
            throw KeychainError.randomGenerationFailed
        }
        return Data(bytes)
    }

    private func hashPIN(_ pin: String, salt: Data) throws -> Data {
        guard let pinData = pin.data(using: .utf8) else {
            throw KeychainError.encodingError
        }
        var combined = Data()
        combined.append(salt)
        combined.append(pinData)
        let digest = SHA256.hash(data: combined)
        return Data(digest)
    }

    private func constantTimeEqual(_ lhs: Data, _ rhs: Data) -> Bool {
        guard lhs.count == rhs.count else { return false }
        var diff: UInt8 = 0
        for (a, b) in zip(lhs, rhs) {
            diff |= (a ^ b)
        }
        return diff == 0
    }

    // MARK: - Keychain CRUD

    private func storeData(_ data: Data, account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return
        }

        if updateStatus == errSecItemNotFound {
            var newItem = query
            newItem[kSecValueData as String] = data
            newItem[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(newItem as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw KeychainError.unexpectedStatus(addStatus)
            }
        } else {
            throw KeychainError.unexpectedStatus(updateStatus)
        }
    }

    private func loadData(account: String) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }
        return result as? Data
    }

    private func deleteItem(account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }
}
