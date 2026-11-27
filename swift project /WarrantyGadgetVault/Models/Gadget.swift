import Foundation
import SwiftData

@Model
final class Gadget {
    var id: UUID
    var productName: String
    var brand: String
    var categoryRawValue: String
    var purchaseDate: Date
    var warrantyDurationMonths: Int
    var serialNumber: String
    var retailerName: String
    var retailerContact: String
    var notes: String
    var receiptImageFileName: String?
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ServiceRecord.gadget)
    var serviceRecords: [ServiceRecord]

    init(
        id: UUID = UUID(),
        productName: String,
        brand: String,
        category: GadgetCategory,
        purchaseDate: Date,
        warrantyDurationMonths: Int,
        serialNumber: String = "",
        retailerName: String = "",
        retailerContact: String = "",
        notes: String = "",
        receiptImageFileName: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        serviceRecords: [ServiceRecord] = []
    ) {
        self.id = id
        self.productName = productName
        self.brand = brand
        self.categoryRawValue = category.rawValue
        self.purchaseDate = purchaseDate
        self.warrantyDurationMonths = warrantyDurationMonths
        self.serialNumber = serialNumber
        self.retailerName = retailerName
        self.retailerContact = retailerContact
        self.notes = notes
        self.receiptImageFileName = receiptImageFileName
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.serviceRecords = serviceRecords
    }

    var category: GadgetCategory {
        get { GadgetCategory(rawValue: categoryRawValue) ?? .mobile }
        set { categoryRawValue = newValue.rawValue }
    }

    var warrantyExpiryDate: Date {
        Date.warrantyExpiryDate(from: purchaseDate, durationMonths: warrantyDurationMonths)
    }

    func warrantyStatus(
        on referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> WarrantyStatus {
        WarrantyStatus.calculate(
            purchaseDate: purchaseDate,
            durationMonths: warrantyDurationMonths,
            referenceDate: referenceDate,
            calendar: calendar
        )
    }

    func daysRemaining(
        on referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> Int {
        referenceDate.daysUntil(warrantyExpiryDate, calendar: calendar)
    }
}
