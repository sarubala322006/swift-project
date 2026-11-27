import SwiftUI

enum AppConstants {
    static let appName = "Warranty & Gadget Receipt Vault"
    static let shortAppName = "Gadget Vault"
    static let appVersion = "1.0.0"
    static let buildNumber = "1"
    static let expiringSoonThresholdDays = WarrantyStatus.expiringSoonThresholdDays
    static let receiptsDirectoryName = "Receipts"

    enum UserDefaultsKeys {
        static let savedUser = "vault.user.profile"
        static let biometricsEnabled = "vault.settings.biometricsEnabled"
        static let notificationsEnabled = "vault.settings.notificationsEnabled"
        static let hasCompletedInitialSession = "vault.auth.hasCompletedInitialSession"
    }

    enum Layout {
        static let cardCornerRadius: CGFloat = 16
        static let smallCornerRadius: CGFloat = 12
        static let buttonCornerRadius: CGFloat = 14
        static let standardPadding: CGFloat = 16
        static let compactPadding: CGFloat = 12
        static let sectionSpacing: CGFloat = 20
        static let cardSpacing: CGFloat = 12
    }

    enum Colors {
        static let primaryAccent = Color("AccentColor")
        static let vaultIndigo = Color(red: 0.22, green: 0.34, blue: 0.90)
        static let vaultTeal = Color(red: 0.08, green: 0.56, blue: 0.64)
        static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
        static let groupedBackground = Color(uiColor: .systemGroupedBackground)
        static let subtleBorder = Color(uiColor: .separator).opacity(0.35)
    }
}
