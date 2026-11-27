import Foundation

/// Centralized application constants and UserDefaults storage keys.
enum AppConstants {
    static let appName = "IOU"
    static let appSubtitle = "Personal Loan & Debt Tracker"

    enum StorageKeys {
        static let selectedCurrencyCode = "selectedCurrencyCode"
        static let selectedTheme = "selectedTheme"
        static let biometricsEnabled = "biometricsEnabled"
        static let appLockEnabled = "appLockEnabled"
        static let notificationsEnabled = "notificationsEnabled"
        static let userDisplayName = "userDisplayName"
        static let userAvatarColorHex = "userAvatarColorHex"
    }

    static let avatarPaletteHex: [String] = [
        "#4169E1",
        "#10B981",
        "#0EA5E9",
        "#F5A623",
        "#8B5CF6",
        "#EC4899"
    ]

    enum Keychain {
        static let service = "com.iou.personalloan.keychain"
        static let pinHashAccount = "iou.pin.hash"
        static let pinSaltAccount = "iou.pin.salt"
    }

    static let categories: [String] = [
        "Personal",
        "Dining & Food",
        "Travel",
        "Rent & Utilities",
        "Shopping",
        "Medical",
        "Education",
        "Business",
        "Emergency",
        "Other"
    ]

    static let pinLength = 4
}

/// Supported theme appearances selectable by the user.
enum AppThemePreference: String, CaseIterable, Identifiable, Sendable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }
}

/// Supported currencies with INR as default.
enum SupportedCurrency: String, CaseIterable, Identifiable, Sendable {
    case inr = "INR"
    case usd = "USD"
    case eur = "EUR"
    case gbp = "GBP"
    case aed = "AED"
    case jpy = "JPY"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .inr: return "₹"
        case .usd: return "$"
        case .eur: return "€"
        case .gbp: return "£"
        case .aed: return "AED"
        case .jpy: return "¥"
        }
    }

    var displayName: String {
        switch self {
        case .inr: return "Indian Rupee (₹)"
        case .usd: return "US Dollar ($)"
        case .eur: return "Euro (€)"
        case .gbp: return "British Pound (£)"
        case .aed: return "UAE Dirham (AED)"
        case .jpy: return "Japanese Yen (¥)"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .inr: return "en_IN"
        case .usd: return "en_US"
        case .eur: return "de_DE"
        case .gbp: return "en_GB"
        case .aed: return "en_AE"
        case .jpy: return "ja_JP"
        }
    }
}
