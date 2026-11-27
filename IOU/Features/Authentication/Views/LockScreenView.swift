import SwiftUI

/// Biometric (Face ID / Touch ID) and Keychain-backed PIN authentication gate.
struct LockScreenView: View {
    @Bindable var viewModel: AuthenticationViewModel

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 18), count: 3)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppTheme.darkBackground, AppTheme.navy],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                HStack {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            viewModel.returnToFrontPage()
                        }
                    } label: {
                        Label("Front Page", systemImage: "chevron.left")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                    Spacer()
                }

                Spacer(minLength: 8)

                headerSection

                pinDotsSection

                if let statusMessage = viewModel.statusMessage {
                    Text(statusMessage)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.mint)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                } else if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.danger)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                }

                if viewModel.showPINPad || viewModel.needsInitialPinSetup {
                    keypadSection
                } else {
                    biometricPromptCard
                }

                Spacer(minLength: 12)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .task {
            await viewModel.triggerInitialBiometricsIfNeeded()
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.primaryBlue.opacity(0.20))
                    .frame(width: 78, height: 78)

                Image(systemName: viewModel.needsInitialPinSetup ? "lock.badge.plus" : "lock.shield.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(AppTheme.mint)
            }

            Text(AppConstants.appName)
                .font(.title.bold())
                .foregroundStyle(.white)

            Text(headerSubtitle)
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
    }

    private var headerSubtitle: String {
        if viewModel.needsInitialPinSetup {
            return viewModel.isConfirmingSetupPIN
                ? "Re-enter your \(AppConstants.pinLength)-digit PIN to confirm"
                : "Create a \(AppConstants.pinLength)-digit PIN to protect your financial ledger"
        }
        return "Authenticate to access your personal loan records"
    }

    private var pinDotsSection: some View {
        HStack(spacing: 18) {
            ForEach(0..<AppConstants.pinLength, id: \.self) { index in
                let isFilled = index < viewModel.enteredPIN.count
                Circle()
                    .fill(isFilled ? AppTheme.mint : Color.white.opacity(0.18))
                    .frame(width: 16, height: 16)
                    .overlay(
                        Circle()
                            .stroke(isFilled ? AppTheme.mint : Color.white.opacity(0.35), lineWidth: 1.5)
                    )
                    .scaleEffect(isFilled ? 1.12 : 1.0)
                    .animation(.spring(response: 0.2, dampingFraction: 0.7), value: viewModel.enteredPIN.count)
            }
        }
        .modifier(ShakeEffect(animatableData: CGFloat(viewModel.pinShakeTrigger)))
        .animation(.default, value: viewModel.pinShakeTrigger)
    }

    private var biometricPromptCard: some View {
        VStack(spacing: 16) {
            Button {
                Task {
                    await viewModel.authenticateWithBiometrics()
                }
            } label: {
                VStack(spacing: 12) {
                    Image(systemName: viewModel.biometricType.systemImage)
                        .font(.system(size: 42))
                        .foregroundStyle(AppTheme.mint)

                    Text("Unlock with \(viewModel.biometricType.displayName)")
                        .font(.headline)
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(AppTheme.darkCard)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(AppTheme.primaryBlue.opacity(0.45), lineWidth: 1)
                )
            }
            .disabled(viewModel.isAuthenticatingBiometrics)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    viewModel.showPINPad = true
                }
            } label: {
                Text("Use Passcode PIN Instead")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .padding(.vertical, 8)
            }
        }
        .padding(.top, 8)
    }

    private var keypadSection: some View {
        VStack(spacing: 18) {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(1...9, id: \.self) { digit in
                    keypadButton(label: "\(digit)") {
                        viewModel.appendDigit("\(digit)")
                    }
                }

                // Bottom-left: Biometric button when available during unlock
                if !viewModel.needsInitialPinSetup && viewModel.biometricsEnabled && viewModel.biometricsAvailable {
                    Button {
                        Task {
                            await viewModel.authenticateWithBiometrics()
                        }
                    } label: {
                        Image(systemName: viewModel.biometricType.systemImage)
                            .font(.title2.weight(.medium))
                            .foregroundStyle(AppTheme.mint)
                            .frame(width: 72, height: 72)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Authenticate with \(viewModel.biometricType.displayName)")
                } else {
                    Color.clear
                        .frame(width: 72, height: 72)
                }

                keypadButton(label: "0") {
                    viewModel.appendDigit("0")
                }

                Button {
                    viewModel.deleteLastDigit()
                } label: {
                    Image(systemName: "delete.left.fill")
                        .font(.title3)
                        .foregroundStyle(Color.white.opacity(0.85))
                        .frame(width: 72, height: 72)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .accessibilityLabel("Delete digit")
            }
            .frame(maxWidth: 270)

            if viewModel.needsInitialPinSetup && viewModel.isConfirmingSetupPIN {
                Button("Start Over") {
                    viewModel.resetInitialPINSetup()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.75))
            }
        }
    }

    private func keypadButton(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.title.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 72, height: 72)
                .background(Color.white.opacity(0.11))
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
        }
    }
}

/// Privacy cover shown in app switcher / inactive states to hide financial balances.
struct PrivacyShieldOverlay: View {
    var body: some View {
        ZStack {
            AppTheme.darkBackground
                .ignoresSafeArea()

            VStack(spacing: 14) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(AppTheme.mint)

                Text(AppConstants.appName)
                    .font(.title2.bold())
                    .foregroundStyle(.white)

                Text("Protected Ledger")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.7))
            }
        }
    }
}

private struct ShakeEffect: GeometryEffect {
    var amount: CGFloat = 10
    var shakesPerUnit: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(
            CGAffineTransform(translationX: amount * sin(animatableData * .pi * shakesPerUnit), y: 0)
        )
    }
}
