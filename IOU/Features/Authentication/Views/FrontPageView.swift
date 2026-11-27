import SwiftUI

/// Application front page presented on launch before PIN / biometric authentication.
struct FrontPageView: View {
    @Bindable var viewModel: AuthenticationViewModel

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppTheme.darkBackground, AppTheme.navy],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer(minLength: 12)

                brandEmblem

                VStack(spacing: 8) {
                    Text(AppConstants.appName)
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text(AppConstants.appSubtitle)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(AppTheme.mint)

                    Text("Track what you lend, borrow, and split — privately on your iPhone.")
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.top, 2)
                }

                VStack(spacing: 12) {
                    featureCard(
                        icon: "arrow.left.arrow.right.circle.fill",
                        tint: AppTheme.primaryBlue,
                        title: "Lending, Borrowing & Split Bills",
                        subtitle: "Real-time net position, receivables, and payables in INR or global currencies."
                    )

                    featureCard(
                        icon: "chart.bar.xaxis",
                        tint: AppTheme.mint,
                        title: "Repayment & Overdue Tracking",
                        subtitle: "Log partial or full settlements with automatic status updates and reminders."
                    )

                    featureCard(
                        icon: "lock.shield.fill",
                        tint: AppTheme.warning,
                        title: "Biometric & Keychain Protected",
                        subtitle: "100% offline storage guarded by Face ID, Touch ID, and salted PIN security."
                    )
                }
                .padding(.top, 4)

                Spacer(minLength: 8)

                VStack(spacing: 10) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            viewModel.proceedFromFrontPage()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(ctaTitle)
                                .font(.headline)
                            Image(systemName: "arrow.right")
                                .font(.subheadline.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [AppTheme.primaryBlue, AppTheme.primaryBlue.opacity(0.85)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: AppTheme.primaryBlue.opacity(0.35), radius: 12, y: 6)
                    }

                    Label("Offline-First • Zero Cloud Sync", systemImage: "checkmark.shield.fill")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.60))
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
    }

    private var ctaTitle: String {
        if !viewModel.appLockEnabled && !viewModel.needsInitialPinSetup {
            return "Open Dashboard"
        }
        return viewModel.needsInitialPinSetup ? "Get Started & Set PIN" : "Continue to PIN / Unlock"
    }

    private var brandEmblem: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(AppTheme.mint.opacity(0.88))
                .frame(width: 82, height: 70)
                .rotationEffect(.degrees(-8))
                .offset(x: -10, y: -4)

            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [AppTheme.primaryBlue, Color(hex: "#2E52C4")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 88, height: 76)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.white.opacity(0.25), lineWidth: 1.5)
                )
                .overlay(
                    Text("IOU")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                )
                .shadow(color: Color.black.opacity(0.35), radius: 14, y: 8)
        }
        .frame(height: 92)
    }

    private func featureCard(icon: String, tint: Color, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(tint.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.70))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(AppTheme.darkCard.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}
