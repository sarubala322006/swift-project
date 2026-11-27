import Foundation

extension Date {
    /// Returns the start of the day for this date in the given calendar.
    func startOfDay(in calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: self)
    }

    /// Returns a new date by adding the specified number of calendar months.
    func addingMonths(_ months: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .month, value: months, to: self) ?? self
    }

    /// Calculates whole calendar days from the start of `self` to the start of `targetDate`.
    func daysUntil(_ targetDate: Date, calendar: Calendar = .current) -> Int {
        let fromDay = startOfDay(in: calendar)
        let toDay = targetDate.startOfDay(in: calendar)
        let components = calendar.dateComponents([.day], from: fromDay, to: toDay)
        return components.day ?? 0
    }

    /// Calculates a calendar-aware warranty expiry date from a purchase date and duration in months.
    static func warrantyExpiryDate(
        from purchaseDate: Date,
        durationMonths: Int,
        calendar: Calendar = .current
    ) -> Date {
        let normalizedStart = purchaseDate.startOfDay(in: calendar)
        let clampedDuration = max(0, durationMonths)
        return calendar.date(byAdding: .month, value: clampedDuration, to: normalizedStart) ?? normalizedStart
    }
}
