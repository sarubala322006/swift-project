import Foundation
import Observation
import PhotosUI
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AddGadgetViewModel {
    var productName: String = ""
    var brand: String = ""
    var selectedCategory: GadgetCategory? = nil
    var purchaseDate: Date = .now
    var warrantyDurationText: String = "12"
    var serialNumber: String = ""
    var retailerName: String = ""
    var retailerContact: String = ""
    var notes: String = ""

    var selectedPhotoItem: PhotosPickerItem?
    var receiptImageData: Data?
    var isLoadingImage: Bool = false

    var validationResult = GadgetFormValidationResult()
    var hasAttemptedSubmit: Bool = false
    var isSaving: Bool = false
    var errorMessage: String?
    var didSaveSuccessfully: Bool = false

    var warrantyDurationMonths: Int {
        Int(warrantyDurationText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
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
                receiptImageData = data
            }
        } catch {
            errorMessage = "Unable to load selected receipt image."
        }
    }

    func removeReceiptImage() {
        selectedPhotoItem = nil
        receiptImageData = nil
    }

    func setDurationPreset(_ months: Int) {
        warrantyDurationText = "\(months)"
        if hasAttemptedSubmit {
            validate()
        }
    }

    @discardableResult
    func validate() -> Bool {
        validationResult = ValidationHelper.validateGadgetForm(
            productName: productName,
            brand: brand,
            category: selectedCategory,
            purchaseDate: purchaseDate,
            warrantyDurationMonths: warrantyDurationMonths
        )
        return validationResult.isValid
    }

    func saveGadget(
        using modelContext: ModelContext,
        notificationsEnabled: Bool
    ) -> Bool {
        hasAttemptedSubmit = true
        errorMessage = nil

        guard validate() else {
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
            receiptImageData: receiptImageData
        )

        let service = GadgetService(modelContext: modelContext)
        do {
            try service.createGadget(from: draft, notificationsEnabled: notificationsEnabled)
            didSaveSuccessfully = true
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
