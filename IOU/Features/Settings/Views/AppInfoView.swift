import SwiftUI

/// Displays application version, architecture details, and developer overview.
struct AppInfoView: View {
    private var versionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    Image(systemName: "creditcard.and.123")
                        .font(.system(size: 42))
                        .foregroundStyle(AppTheme.primaryBlue)
                        .padding(14)
                        .background(AppTheme.primaryBlue.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Text("IOU – Personal Loan & Debt Tracker")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Version \(versionString)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            Section("Technical Architecture") {
                row(label: "Architecture", value: "MVVM + Services")
                row(label: "UI Framework", value: "SwiftUI + Swift Charts")
                row(label: "Persistence", value: "SwiftData (Offline-First)")
                row(label: "Security", value: "LocalAuthentication + Keychain")
                row(label: "Minimum iOS", value: "iOS 17.0")
            }
        }
        .navigationTitle("App Info")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .font(.subheadline)
    }
}
