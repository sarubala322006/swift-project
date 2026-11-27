import Foundation
import Observation
import PhotosUI
import SwiftData
import SwiftUI

@MainActor
@Observable
final class EditGadgetViewModel {
    private let gadget: Gadget
    private let receiptStore = ReceiptImageStore()

    var productName: String
    var brand: String
    var selectedCategory: GadgetCategory?
    var purchaseDate: Date
    var warrantyDurationText: String
    var serialNumber: String
    var retailerName: String
    var retailerContact: String
    var notes: String

    var selectedPhotoItem: PhotosPickerItem?
    var newReceiptImageData: Data?
    var existingReceiptImage: UIImage?
    var removeExistingReceipt: Bool = false
    var isLoadingImage: Bool = false

    var validationResult = GadgetFormValidationResult()
    var isSaving: Bool = false
    var errorMessage: String?
    var didSaveSuccessfully: Bool = false

    init(gadget: Gadget) {
        self.gadget = gadget
        self.productName = gadget.productName
        self.brand = gadget.brand
        self.selectedCategory = gadget.category
        self.purchaseDate = gadget.purchaseDate
        self.warrantyDurationText = "\(gadget.warrantyDurationMonths)"
        self.serialNumber = gadget.serialNumber
        self.retailerName = gadget.retailerName
        self.retailerContact = gadget.retailerContact
        self.notes = gadget.notes
        self.existingReceiptImage = receiptStore.loadImage(fileName: gadget.receiptImageFileName)
    }

    var warrantyDurationMonths: Int {
        Int(warrantyDurationText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    var displayedReceiptImage: UIImage? {
        if let newReceiptImageData, let image = UIImage(data: newReceiptImageData) {
            return image
        }
        return removeExistingReceipt ? nil : existingReceiptImage
    }

    var computedExpiryDate: Date? {
        guard warrantyDurationMonths > 0 else { return nil }
        return Date.warrantyExpiryDate(from: purchaseDate, durationMonths: warrantyDurationMonths)
    }

    func loadSelectedPhoto() async {
        guard let selectedPhotoItem else { return }
        isLoadingImage = true
        defer { isLoadingImage = false }

        do {
            if let data = try await selectedPhotoItem.loadTransferable(type: Data.self) {
                newReceiptImageData = data
                removeExistingReceipt = false
            }
        } catch {
            errorMessage = "Unable to load selected receipt image."
        }
    }

    func removeReceipt() {
        selectedPhotoItem = nil
        newReceiptImageData = nil
        removeExistingReceipt = true
    }

    func saveChanges(
        using modelContext: ModelContext,
        notificationsEnabled: Bool
    ) -> Bool {
        errorMessage = nil
        validationResult = ValidationHelper.validateGadgetForm(
            productName: productName,
            brand: brand,
            category: selectedCategory,
            purchaseDate: purchaseDate,
            warrantyDurationMonths: warrantyDurationMonths
        )
        guard validationResult.isValid else {
            return false
        }

        isSaving = true
        defer { isSaving = false }

        let draft = GadgetDraft(
            productName: productName,
            brand: brand,
            category: selectedCategory,
            purchaseDate: purchaseDate,
            warrantyDurationMonths: warrantyDurationMonths,
            serialNumber: serialNumber,
            retailerName: retailerName,
            retailerContact: retailerContact,
            notes: notes,
            receiptImageData: newReceiptImageData,
            removeExistingReceipt: removeExistingReceipt
        )

        let service = GadgetService(modelContext: modelContext)
        do {
            try service.updateGadget(gadget, with: draft, notificationsEnabled: notificationsEnabled)
            didSaveSuccessfully = true
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
