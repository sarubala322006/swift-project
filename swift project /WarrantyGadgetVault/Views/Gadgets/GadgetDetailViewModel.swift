import Foundation
import Observation
import SwiftData
import UIKit

@MainActor
@Observable
final class GadgetDetailViewModel {
    var showDeleteConfirmation: Bool = false
    var showEditSheet: Bool = false
    var showAddServiceSheet: Bool = false
    var showFullReceipt: Bool = false
    var errorMessage: String?

    func receiptImage(for gadget: Gadget) -> UIImage? {
        ReceiptImageStore().loadImage(fileName: gadget.receiptImageFileName)
    }

    func deleteGadget(_ gadget: Gadget, using modelContext: ModelContext) -> Bool {
        let service = GadgetService(modelContext: modelContext)
        do {
            try service.deleteGadget(gadget)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func addServiceRecord(
        to gadget: Gadget,
        serviceDate: Date,
        provider: String,
        issue: String,
        resolution: String,
        cost: Double,
        using modelContext: ModelContext
    ) -> Bool {
        let service = GadgetService(modelContext: modelContext)
        do {
            try service.addServiceRecord(
                to: gadget,
                serviceDate: serviceDate,
                serviceProvider: provider,
                issueDescription: issue,
                resolutionNotes: resolution,
                cost: cost
            )
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func deleteServiceRecord(
        _ record: ServiceRecord,
        from gadget: Gadget,
        using modelContext: ModelContext
    ) {
        let service = GadgetService(modelContext: modelContext)
        do {
            try service.deleteServiceRecord(record, from: gadget)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
