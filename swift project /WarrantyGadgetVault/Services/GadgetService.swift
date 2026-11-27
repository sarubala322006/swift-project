import Foundation
import SwiftData
import UIKit

struct DashboardStatistics: Equatable, Sendable {
    let totalGadgets: Int
    let activeWarranties: Int
    let expiringSoonWarranties: Int
    let expiredWarranties: Int
}

struct GadgetDraft: Sendable {
    var productName: String
    var brand: String
    var category: GadgetCategory?
    var purchaseDate: Date
    var warrantyDurationMonths: Int
    var serialNumber: String
    var retailerName: String
    var retailerContact: String
    var notes: String
    var receiptImageData: Data?
    var removeExistingReceipt: Bool = false
}

@MainActor
final class GadgetService {
    private let modelContext: ModelContext
    private let receiptStore: ReceiptImageStore
    private let notificationService: NotificationScheduling

    init(
        modelContext: ModelContext,
        receiptStore: ReceiptImageStore = ReceiptImageStore(),
        notificationService: NotificationScheduling = NotificationService()
    ) {
        self.modelContext = modelContext
        self.receiptStore = receiptStore
        self.notificationService = notificationService
    }

    func fetchAllGadgets() throws -> [Gadget] {
        let descriptor = FetchDescriptor<Gadget>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func fetchGadget(by id: UUID) throws -> Gadget? {
        let predicate = #Predicate<Gadget> { $0.id == id }
        var descriptor = FetchDescriptor<Gadget>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    @discardableResult
    func createGadget(
        from draft: GadgetDraft,
        notificationsEnabled: Bool = false
    ) throws -> Gadget {
        let validation = ValidationHelper.validateGadgetForm(
            productName: draft.productName,
            brand: draft.brand,
            category: draft.category,
            purchaseDate: draft.purchaseDate,
            warrantyDurationMonths: draft.warrantyDurationMonths
        )
        guard validation.isValid, let category = draft.category else {
            throw GadgetServiceError.validationFailed(validation.allErrors.first ?? "Invalid gadget input.")
        }

        var receiptFileName: String?
        if let imageData = draft.receiptImageData {
            receiptFileName = try receiptStore.saveImageData(imageData)
        }

        let gadget = Gadget(
            productName: draft.productName.trimmingCharacters(in: .whitespacesAndNewlines),
            brand: draft.brand.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            purchaseDate: draft.purchaseDate,
            warrantyDurationMonths: draft.warrantyDurationMonths,
            serialNumber: draft.serialNumber.trimmingCharacters(in: .whitespacesAndNewlines),
            retailerName: draft.retailerName.trimmingCharacters(in: .whitespacesAndNewlines),
            retailerContact: draft.retailerContact.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            receiptImageFileName: receiptFileName
        )

        modelContext.insert(gadget)
        try modelContext.save()

        if notificationsEnabled {
            Task {
                await notificationService.scheduleWarrantyReminders(for: gadget)
            }
        }

        return gadget
    }

    func updateGadget(
        _ gadget: Gadget,
        with draft: GadgetDraft,
        notificationsEnabled: Bool = false
    ) throws {
        let validation = ValidationHelper.validateGadgetForm(
            productName: draft.productName,
            brand: draft.brand,
            category: draft.category,
            purchaseDate: draft.purchaseDate,
            warrantyDurationMonths: draft.warrantyDurationMonths
        )
        guard validation.isValid, let category = draft.category else {
            throw GadgetServiceError.validationFailed(validation.allErrors.first ?? "Invalid gadget input.")
        }

        let previousFileName = gadget.receiptImageFileName

        if let newImageData = draft.receiptImageData {
            let newFileName = try receiptStore.saveImageData(newImageData)
            gadget.receiptImageFileName = newFileName
            deleteReceiptFileIfUnused(previousFileName, excluding: gadget.id)
        } else if draft.removeExistingReceipt {
            gadget.receiptImageFileName = nil
            deleteReceiptFileIfUnused(previousFileName, excluding: gadget.id)
        }

        gadget.productName = draft.productName.trimmingCharacters(in: .whitespacesAndNewlines)
        gadget.brand = draft.brand.trimmingCharacters(in: .whitespacesAndNewlines)
        gadget.category = category
        gadget.purchaseDate = draft.purchaseDate
        gadget.warrantyDurationMonths = draft.warrantyDurationMonths
        gadget.serialNumber = draft.serialNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        gadget.retailerName = draft.retailerName.trimmingCharacters(in: .whitespacesAndNewlines)
        gadget.retailerContact = draft.retailerContact.trimmingCharacters(in: .whitespacesAndNewlines)
        gadget.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        gadget.updatedAt = .now

        try modelContext.save()

        if notificationsEnabled {
            Task {
                await notificationService.scheduleWarrantyReminders(for: gadget)
            }
        } else {
            let id = gadget.id
            Task {
                await notificationService.cancelReminders(for: id)
            }
        }
    }

    func deleteGadget(_ gadget: Gadget) throws {
        let gadgetID = gadget.id
        let receiptFileName = gadget.receiptImageFileName

        modelContext.delete(gadget)
        try modelContext.save()

        deleteReceiptFileIfUnused(receiptFileName, excluding: gadgetID)

        Task {
            await notificationService.cancelReminders(for: gadgetID)
        }
    }

    @discardableResult
    func addServiceRecord(
        to gadget: Gadget,
        serviceDate: Date,
        serviceProvider: String,
        issueDescription: String,
        resolutionNotes: String,
        cost: Double
    ) throws -> ServiceRecord {
        if let error = ValidationHelper.validateServiceRecord(
            serviceProvider: serviceProvider,
            issueDescription: issueDescription,
            cost: cost
        ) {
            throw GadgetServiceError.validationFailed(error)
        }

        let record = ServiceRecord(
            serviceDate: serviceDate,
            serviceProvider: serviceProvider.trimmingCharacters(in: .whitespacesAndNewlines),
            issueDescription: issueDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            resolutionNotes: resolutionNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            cost: cost,
            gadget: gadget
        )
        gadget.serviceRecords.append(record)
        gadget.updatedAt = .now
        modelContext.insert(record)
        try modelContext.save()
        return record
    }

    func deleteServiceRecord(_ record: ServiceRecord, from gadget: Gadget) throws {
        gadget.serviceRecords.removeAll { $0.id == record.id }
        modelContext.delete(record)
        gadget.updatedAt = .now
        try modelContext.save()
    }

    func loadReceiptImage(for gadget: Gadget) -> UIImage? {
        receiptStore.loadImage(fileName: gadget.receiptImageFileName)
    }

    func rescheduleAllReminders() async {
        guard let gadgets = try? fetchAllGadgets() else { return }
        for gadget in gadgets {
            await notificationService.scheduleWarrantyReminders(for: gadget)
        }
    }

    // MARK: - Calculations & Filtering

    static func calculateDashboardStatistics(
        from gadgets: [Gadget],
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> DashboardStatistics {
        var active = 0
        var expiringSoon = 0
        var expired = 0

        for gadget in gadgets {
            switch gadget.warrantyStatus(on: referenceDate, calendar: calendar) {
            case .active:
                active += 1
            case .expiringSoon:
                expiringSoon += 1
            case .expired:
                expired += 1
            }
        }

        return DashboardStatistics(
            totalGadgets: gadgets.count,
            activeWarranties: active,
            expiringSoonWarranties: expiringSoon,
            expiredWarranties: expired
        )
    }

    static func recentGadgets(from gadgets: [Gadget], limit: Int = 5) -> [Gadget] {
        Array(
            gadgets
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(limit)
        )
    }

    static func filterGadgets(
        _ gadgets: [Gadget],
        searchQuery: String,
        category: GadgetCategory? = nil,
        status: WarrantyStatus? = nil,
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> [Gadget] {
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return gadgets.filter { gadget in
            let matchesCategory = category == nil || gadget.category == category
            let matchesStatus = status == nil || gadget.warrantyStatus(on: referenceDate, calendar: calendar) == status
            let matchesQuery: Bool
            if trimmedQuery.isEmpty {
                matchesQuery = true
            } else {
                matchesQuery =
                    gadget.productName.lowercased().contains(trimmedQuery) ||
                    gadget.brand.lowercased().contains(trimmedQuery) ||
                    gadget.serialNumber.lowercased().contains(trimmedQuery)
            }
            return matchesCategory && matchesStatus && matchesQuery
        }
    }

    private func deleteReceiptFileIfUnused(_ fileName: String?, excluding deletedGadgetID: UUID) {
        guard let fileName, !fileName.isEmpty else { return }
        let descriptor = FetchDescriptor<Gadget>()
        let remaining = (try? modelContext.fetch(descriptor)) ?? []
        let stillReferenced = remaining.contains {
            $0.id != deletedGadgetID && $0.receiptImageFileName == fileName
        }
        if !stillReferenced {
            receiptStore.deleteImageIfExists(fileName: fileName)
        }
    }
}

enum GadgetServiceError: LocalizedError {
    case validationFailed(String)

    var errorDescription: String? {
        switch self {
        case .validationFailed(let message):
            return message
        }
    }
}
