import Foundation

struct GadgetFormValidationResult: Equatable, Sendable {
    var productNameError: String?
    var brandError: String?
    var categoryError: String?
    var purchaseDateError: String?
    var warrantyDurationError: String?

    var isValid: Bool {
        productNameError == nil &&
        brandError == nil &&
        categoryError == nil &&
        purchaseDateError == nil &&
        warrantyDurationError == nil
    }

    var allErrors: [String] {
        [
            productNameError,
            brandError,
            categoryError,
            purchaseDateError,
            warrantyDurationError
        ].compactMap { $0 }
    }
}

enum ValidationHelper {
    static let minimumAllowedYear = 1970
    static let maximumWarrantyMonths = 240

    static func validateProductName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Product name is required."
        }
        if trimmed.count < 2 {
            return "Product name must be at least 2 characters."
        }
        return nil
    }

    static func validateBrand(_ brand: String) -> String? {
        let trimmed = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Brand name is required."
        }
        return nil
    }

    static func validateCategory(_ category: GadgetCategory?) -> String? {
        if category == nil {
            return "Please select a gadget category."
        }
        return nil
    }

    static func validatePurchaseDate(
        _ purchaseDate: Date,
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> String? {
        let purchaseDay = purchaseDate.startOfDay(in: calendar)
        let today = referenceDate.startOfDay(in: calendar)

        if purchaseDay > today {
            return "Purchase date cannot be in the future."
        }

        let year = calendar.component(.year, from: purchaseDay)
        if year < minimumAllowedYear {
            return "Please enter a valid purchase year (\(minimumAllowedYear) or later)."
        }

        return nil
    }

    static func validateWarrantyDuration(_ months: Int) -> String? {
        if months <= 0 {
            return "Warranty duration must be greater than 0 months."
        }
        if months > maximumWarrantyMonths {
            return "Warranty duration cannot exceed \(maximumWarrantyMonths) months."
        }
        return nil
    }

    static func validateGadgetForm(
        productName: String,
        brand: String,
        category: GadgetCategory?,
        purchaseDate: Date,
        warrantyDurationMonths: Int,
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> GadgetFormValidationResult {
        GadgetFormValidationResult(
            productNameError: validateProductName(productName),
            brandError: validateBrand(brand),
            categoryError: validateCategory(category),
            purchaseDateError: validatePurchaseDate(
                purchaseDate,
                referenceDate: referenceDate,
                calendar: calendar
            ),
            warrantyDurationError: validateWarrantyDuration(warrantyDurationMonths)
        )
    }

    static func validateEmail(_ email: String) -> String? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Email address is required."
        }
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        if trimmed.range(of: pattern, options: .regularExpression) == nil {
            return "Enter a valid email address."
        }
        return nil
    }

    static func validatePassword(_ password: String) -> String? {
        if password.isEmpty {
            return "Passcode or password is required."
        }
        if password.count < 6 {
            return "Password must be at least 6 characters."
        }
        return nil
    }

    static func validateServiceRecord(
        serviceProvider: String,
        issueDescription: String,
        cost: Double
    ) -> String? {
        if serviceProvider.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Service provider is required."
        }
        if issueDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Issue description is required."
        }
        if cost < 0 {
            return "Service cost cannot be negative."
        }
        return nil
    }
}
