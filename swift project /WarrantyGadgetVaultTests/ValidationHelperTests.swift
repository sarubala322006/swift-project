import XCTest
@testable import WarrantyGadgetVault

final class ValidationHelperTests: XCTestCase {
    private var calendar: Calendar!
    private var referenceDate: Date!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        referenceDate = calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12))!
    }

    func testValidGadgetFormPassesValidation() {
        let result = ValidationHelper.validateGadgetForm(
            productName: "iPhone 16 Pro",
            brand: "Apple",
            category: .mobile,
            purchaseDate: referenceDate,
            warrantyDurationMonths: 12,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.allErrors.isEmpty)
    }

    func testMissingMandatoryFieldsReturnErrors() {
        let result = ValidationHelper.validateGadgetForm(
            productName: "   ",
            brand: "",
            category: nil,
            purchaseDate: referenceDate,
            warrantyDurationMonths: 0,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertFalse(result.isValid)
        XCTAssertNotNil(result.productNameError)
        XCTAssertNotNil(result.brandError)
        XCTAssertNotNil(result.categoryError)
        XCTAssertNotNil(result.warrantyDurationError)
    }

    func testFuturePurchaseDateIsInvalid() {
        let futureDate = calendar.date(byAdding: .day, value: 1, to: referenceDate)!
        let error = ValidationHelper.validatePurchaseDate(
            futureDate,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNotNil(error)
    }

    func testPre1970PurchaseDateIsInvalid() {
        let oldDate = calendar.date(from: DateComponents(year: 1969, month: 12, day: 31))!
        let error = ValidationHelper.validatePurchaseDate(
            oldDate,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNotNil(error)
    }

    func testNegativeAndZeroWarrantyDurationAreInvalid() {
        XCTAssertNotNil(ValidationHelper.validateWarrantyDuration(0))
        XCTAssertNotNil(ValidationHelper.validateWarrantyDuration(-6))
        XCTAssertNil(ValidationHelper.validateWarrantyDuration(1))
    }

    func testEmailAndPasswordValidation() {
        XCTAssertNotNil(ValidationHelper.validateEmail("not-an-email"))
        XCTAssertNil(ValidationHelper.validateEmail("alex@example.com"))
        XCTAssertNotNil(ValidationHelper.validatePassword("123"))
        XCTAssertNil(ValidationHelper.validatePassword("vault123"))
    }
}
