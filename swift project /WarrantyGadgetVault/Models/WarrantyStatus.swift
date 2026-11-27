import SwiftUI

enum WarrantyStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case active = "Active"
    case expiringSoon = "Expiring Soon"
    case expired = "Expired"

    var id: String { rawValue }

    var title: String { rawValue }

    var sfSymbol: String {
        switch self {
        case .active:
            return "checkmark.shield.fill"
        case .expiringSoon:
            return "exclamationmark.triangle.fill"
        case .expired:
            return "xmark.shield.fill"
        }
    }

    var color: Color {
        switch self {
        case .active:
            return .green
        case .expiringSoon:
            return .orange
        case .expired:
            return .red
        }
    }

    static let expiringSoonThresholdDays = 30

    /// Calculates warranty status using calendar-aware day differences:
    /// - Expired: warranty duration <= 0 or expiry date has passed (`daysRemaining < 0`)
    /// - Expiring Soon: not expired and `0...30` days remaining
    /// - Active: more than 30 days remaining
    static func calculate(
        purchaseDate: Date,
        durationMonths: Int,
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> WarrantyStatus {
        guard durationMonths > 0 else {
            return .expired
        }

        let expiryDate = Date.warrantyExpiryDate(
            from: purchaseDate,
            durationMonths: durationMonths,
            calendar: calendar
        )
        let daysRemaining = referenceDate.daysUntil(expiryDate, calendar: calendar)

        if daysRemaining < 0 {
            return .expired
        } else if daysRemaining <= expiringSoonThresholdDays {
            return .expiringSoon
        } else {
            return .active
        }
    }
}
