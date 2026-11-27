import XCTest
@testable import IOU

final class KeychainServiceTests: XCTestCase {
    private var keychain: KeychainService!

    override func setUp() {
        super.setUp()
        keychain = KeychainService(service: "com.iou.personalloan.tests.\(UUID().uuidString)")
    }

    override func tearDown() {
        try? keychain.deletePIN()
        super.tearDown()
    }

    func testSaveVerifyAndDeleteHashedPIN() throws {
        XCTAssertFalse(keychain.hasPIN())

        try keychain.savePIN("2580")
        XCTAssertTrue(keychain.hasPIN())
        XCTAssertTrue(try keychain.verifyPIN("2580"))
        XCTAssertFalse(try keychain.verifyPIN("1234"))

        // Update PIN
        try keychain.savePIN("9090")
        XCTAssertFalse(try keychain.verifyPIN("2580"))
        XCTAssertTrue(try keychain.verifyPIN("9090"))

        // Invalid format rejected
        XCTAssertThrowsError(try keychain.savePIN("12"))
        XCTAssertThrowsError(try keychain.savePIN("abcd"))

        try keychain.deletePIN()
        XCTAssertFalse(keychain.hasPIN())
    }
}

private final class MockAuthService: AuthenticationServicing {
    var biometricType: BiometricType = .faceID
    var available: Bool = true
    var nextResult: Result<Void, AuthenticationError> = .success(())

    func detectBiometricType() -> BiometricType { biometricType }
    func isBiometricAvailable() -> (available: Bool, error: AuthenticationError?) {
        (available, available ? nil : .biometryNotAvailable)
    }
    func authenticateWithBiometrics(reason: String) async -> Result<Void, AuthenticationError> {
        nextResult
    }
}

@MainActor
final class AuthenticationViewModelTests: XCTestCase {
    private var keychain: KeychainService!

    override func setUp() {
        super.setUp()
        keychain = KeychainService(service: "com.iou.personalloan.authvm.tests.\(UUID().uuidString)")
    }

    override func tearDown() {
        try? keychain.deletePIN()
        super.tearDown()
    }

    func testInitialPINSetupAndUnlockFlow() async {
        let auth = MockAuthService()
        let vm = AuthenticationViewModel(authService: auth, keychainService: keychain)

        XCTAssertFalse(vm.hasDismissedFrontPage)
        XCTAssertTrue(vm.needsInitialPinSetup)
        XCTAssertFalse(vm.isUnlocked)

        vm.proceedFromFrontPage()
        XCTAssertTrue(vm.hasDismissedFrontPage)
        XCTAssertFalse(vm.isUnlocked)

        // Enter 1234 then confirm 1234
        for d in ["1", "2", "3", "4"] { vm.appendDigit(d) }
        XCTAssertTrue(vm.isConfirmingSetupPIN)
        for d in ["1", "2", "3", "4"] { vm.appendDigit(d) }

        XCTAssertFalse(vm.needsInitialPinSetup)
        XCTAssertTrue(vm.isUnlocked)
        XCTAssertTrue(keychain.hasPIN())

        // Lock and verify wrong PIN vs correct PIN
        vm.lockApp()
        XCTAssertFalse(vm.isUnlocked)

        for d in ["0", "0", "0", "0"] { vm.appendDigit(d) }
        XCTAssertFalse(vm.isUnlocked)
        XCTAssertEqual(vm.failedAttempts, 1)

        for d in ["1", "2", "3", "4"] { vm.appendDigit(d) }
        XCTAssertTrue(vm.isUnlocked)
        XCTAssertEqual(vm.failedAttempts, 0)
    }

    func testBiometricLockoutFallsBackToPINPad() async throws {
        try keychain.savePIN("4321")
        let auth = MockAuthService()
        auth.nextResult = .failure(.biometryLockout)

        let vm = AuthenticationViewModel(authService: auth, keychainService: keychain)
        await vm.authenticateWithBiometrics()

        XCTAssertFalse(vm.isUnlocked)
        XCTAssertTrue(vm.showPINPad)
        XCTAssertNotNil(vm.errorMessage)
    }
}

