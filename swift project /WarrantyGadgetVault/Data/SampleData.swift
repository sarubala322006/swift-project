import Foundation
import SwiftData

enum SampleData {
    static func makeSampleGadgets(referenceDate: Date = .now, calendar: Calendar = .current) -> [Gadget] {
        let activePhonePurchase = calendar.date(byAdding: .month, value: -4, to: referenceDate) ?? referenceDate
        let laptopPurchase = calendar.date(byAdding: .month, value: -11, to: referenceDate) ?? referenceDate
        let expiringSoonPurchase = calendar.date(
            byAdding: .day,
            value: 15,
            to: calendar.date(byAdding: .month, value: -12, to: referenceDate) ?? referenceDate
        ) ?? referenceDate
        let expiredAudioPurchase = calendar.date(byAdding: .month, value: -18, to: referenceDate) ?? referenceDate

        let phone = Gadget(
            productName: "iPhone 16 Pro",
            brand: "Apple",
            category: .mobile,
            purchaseDate: activePhonePurchase,
            warrantyDurationMonths: 24,
            serialNumber: "SN-APPL-994812",
            retailerName: "Apple Store Fifth Ave",
            retailerContact: "support@apple.com",
            notes: "AppleCare+ coverage with accidental damage protection."
        )

        let laptop = Gadget(
            productName: "MacBook Pro 14\"",
            brand: "Apple",
            category: .laptop,
            purchaseDate: laptopPurchase,
            warrantyDurationMonths: 12,
            serialNumber: "C02ZN38KLVDL",
            retailerName: "Best Buy",
            retailerContact: "+1 (888) 237-8289",
            notes: "Used for mobile software development."
        )
        let laptopService = ServiceRecord(
            serviceDate: calendar.date(byAdding: .month, value: -2, to: referenceDate) ?? referenceDate,
            serviceProvider: "Apple Authorized Service Center",
            issueDescription: "Routine thermal paste & fan cleaning",
            resolutionNotes: "Cleaned cooling assembly and verified battery health at 98%.",
            cost: 0,
            gadget: laptop
        )
        laptop.serviceRecords = [laptopService]

        let appliance = Gadget(
            productName: "Dyson V15 Detect",
            brand: "Dyson",
            category: .homeAppliance,
            purchaseDate: expiringSoonPurchase,
            warrantyDurationMonths: 12,
            serialNumber: "DYS-V15-44210",
            retailerName: "Dyson Direct",
            retailerContact: "questions@dyson.com",
            notes: "Includes laser fluffy cleaner head."
        )

        let headphones = Gadget(
            productName: "WH-1000XM5",
            brand: "Sony",
            category: .audio,
            purchaseDate: expiredAudioPurchase,
            warrantyDurationMonths: 12,
            serialNumber: "SNY-XM5-77219",
            retailerName: "B&H Photo",
            retailerContact: "cs@bhphotovideo.com",
            notes: "Midnight blue noise-canceling headphones."
        )

        return [phone, laptop, appliance, headphones]
    }

    @MainActor
    static func populateSampleData(into context: ModelContext) throws {
        let gadgets = makeSampleGadgets()
        for gadget in gadgets {
            context.insert(gadget)
        }
        try context.save()
    }
}
