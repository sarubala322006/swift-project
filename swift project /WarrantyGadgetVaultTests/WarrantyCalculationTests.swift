import XCTest
@testable import WarrantyGadgetVault

final class WarrantyCalculationTests: XCTestCase {
    private var calendar: Calendar!
    private var referenceDate: Date!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        referenceDate = calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12))!
    }

    func testWarrantyExpiryCalculationAddsCalendarMonths() {
        let purchaseDate = calendar.date(from: DateComponents(year: 2025, month: 6, day: 15))!
        let expiry = Date.warrantyExpiryDate(from: purchaseDate, durationMonths: 12, calendar: calendar)
        let expected = calendar.date(from: DateComponents(year: 2026, month: 6, day: 15))!

        XCTAssertEqual(expiry, expected)
    }

    func testWarrantyExpiryHandlesMonthEndClamping() {
        let purchaseDate = calendar.date(from: DateComponents(year: 2025, month: 1, day: 31))!
        let expiry = Date.warrantyExpiryDate(from: purchaseDate, durationMonths: 1, calendar: calendar)
        let expected = calendar.date(from: DateComponents(year: 2025, month: 2, day: 28))!

        XCTAssertEqual(expiry, expected)
    }

    func testActiveWarrantyMoreThanThirtyDaysRemaining() {
        let expiryTarget = calendar.date(byAdding: .day, value: 31, to: referenceDate)!
        let exactPurchase = calendar.date(byAdding: .month, value: -12, to: expiryTarget)!

        let status = WarrantyStatus.calculate(
            purchaseDate: exactPurchase,
            durationMonths: 12,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertEqual(status, .active)
    }

    func testWarrantyExpiringInExactlyThirtyDaysIsExpiringSoon() {
        let expiryTarget = calendar.date(byAdding: .day, value: 30, to: referenceDate)!
        let purchaseDate = calendar.date(byAdding: .month, value: -12, to: expiryTarget)!

        let status = WarrantyStatus.calculate(
            purchaseDate: purchaseDate,
            durationMonths: 12,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertEqual(status, .expiringSoon)
    }

    func testWarrantyExpiringTodayIsExpiringSoon() {
        let purchaseDate = calendar.date(byAdding: .month, value: -12, to: referenceDate)!

        let status = WarrantyStatus.calculate(
            purchaseDate: purchaseDate,
            durationMonths: 12,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertEqual(status, .expiringSoon)
    }

    func testAlreadyExpiredWarrantyReturnsExpired() {
        let expiryTarget = calendar.date(byAdding: .day, value: -1, to: referenceDate)!
        let purchaseDate = calendar.date(byAdding: .month, value: -12, to: expiryTarget)!

        let status = WarrantyStatus.calculate(
            purchaseDate: purchaseDate,
            durationMonths: 12,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertEqual(status, .expired)
    }

    func testZeroWarrantyDurationReturnsExpired() {
        let status = WarrantyStatus.calculate(
            purchaseDate: referenceDate,
            durationMonths: 0,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertEqual(status, .expired)
    }
}
