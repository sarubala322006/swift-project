import Foundation

enum FormatHelper {
    private static let mediumDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter
    }()

    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    static func formatDate(_ date: Date) -> String {
        mediumDateFormatter.string(from: date)
    }

    static func formatShortDate(_ date: Date) -> String {
        shortDateFormatter.string(from: date)
    }

    static func formatCurrency(_ amount: Double) -> String {
        currencyFormatter.string(from: NSNumber(value: amount)) ?? String(format: "$%.2f", amount)
    }

    static func formatWarrantyDuration(months: Int) -> String {
        if months <= 0 {
            return "0 months"
        }
        if months == 1 {
            return "1 month"
        }
        if months % 12 == 0 {
            let years = months / 12
            let yearUnit = years == 1 ? "yr" : "yrs"
            return "\(months) months (\(years) \(yearUnit))"
        }
        return "\(months) months"
    }

    static func formatRemainingDays(_ days: Int) -> String {
        if days < 0 {
            let overdue = abs(days)
            return overdue == 1 ? "Expired 1 day ago" : "Expired \(overdue) days ago"
        }
        if days == 0 {
            return "Expires today"
        }
        if days == 1 {
            return "1 day left"
        }
        return "\(days) days left"
    }
}
