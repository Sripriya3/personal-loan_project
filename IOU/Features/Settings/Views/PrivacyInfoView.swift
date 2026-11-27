import SwiftUI

/// Explains IOU's offline-first architecture, Keychain PIN hashing, and zero data-collection guarantees.
struct PrivacyInfoView: View {
    var body: some View {
        List {
            Section("Offline-First Guarantee") {
                infoRow(
                    icon: "iphone.gen3",
                    title: "100% On-Device Storage",
                    detail: "All loan records and repayment histories are stored locally using Apple SwiftData. Nothing leaves your device."
                )
                infoRow(
                    icon: "wifi.slash",
                    title: "Zero Network Tracking",
                    detail: "IOU operates completely offline with no remote servers, analytics SDKs, or third-party cloud sync."
                )
            }

            Section("Authentication & Keychain") {
                infoRow(
                    icon: "faceid",
                    title: "Biometric Protection",
                    detail: "Face ID and Touch ID verification runs exclusively through Apple LocalAuthentication hardware enclaves."
                )
                infoRow(
                    icon: "key.fill",
                    title: "Salted SHA-256 PIN",
                    detail: "Your fallback PIN is never stored in plain text. IOU generates a cryptographic 16-byte salt and stores only the SHA-256 digest in the iOS Keychain."
                )
                infoRow(
                    icon: "eye.slash.fill",
                    title: "App Switcher Shield",
                    detail: "Financial figures are masked whenever IOU moves to the background or app switcher, and re-authentication is enforced upon return."
                )
            }
        }
        .navigationTitle("Privacy & Security")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func infoRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(AppTheme.primaryBlue)
                .frame(width: 28)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(.vertical, 4)
    }
}
