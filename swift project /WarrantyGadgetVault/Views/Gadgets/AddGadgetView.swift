import PhotosUI
import SwiftData
import SwiftUI

struct AddGadgetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthenticationService.self) private var authService

    @State private var viewModel = AddGadgetViewModel()

    private let durationPresets = [6, 12, 24, 36]

    var body: some View {
        NavigationStack {
            Form {
                productInfoSection
                warrantySection
                retailerSection
                receiptSection
                notesSection

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Register Gadget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .fontWeight(.semibold)
                    .disabled(viewModel.isSaving)
                }
            }
            .onChange(of: viewModel.selectedPhotoItem) { _, _ in
                Task {
                    await viewModel.loadSelectedPhoto()
                }
            }
            .alert("Gadget Registered", isPresented: $viewModel.didSaveSuccessfully) {
                Button("Done") {
                    dismiss()
                }
            } message: {
                Text("\(viewModel.productName) has been saved to your Warranty Vault.")
            }
        }
    }

    private var productInfoSection: some View {
        Section("Gadget Details") {
            VStack(alignment: .leading, spacing: 4) {
                TextField("Product Name *", text: $viewModel.productName)
                if let error = viewModel.validationResult.productNameError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                TextField("Brand *", text: $viewModel.brand)
                if let error = viewModel.validationResult.brandError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Picker("Category *", selection: $viewModel.selectedCategory) {
                    Text("Select Category").tag(GadgetCategory?.none)
                    ForEach(GadgetCategory.allCases) { category in
                        Label(category.displayName, systemImage: category.sfSymbol)
                            .tag(Optional(category))
                    }
                }
                if let error = viewModel.validationResult.categoryError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            TextField("Serial Number (Optional)", text: $viewModel.serialNumber)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
        }
    }

    private var warrantySection: some View {
        Section("Purchase & Warranty") {
            VStack(alignment: .leading, spacing: 4) {
                DatePicker(
                    "Purchase Date",
                    selection: $viewModel.purchaseDate,
                    displayedComponents: .date
                )
                if let error = viewModel.validationResult.purchaseDateError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Warranty Duration (Months)")
                    Spacer()
                    TextField("12", text: $viewModel.warrantyDurationText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 72)
                        .textFieldStyle(.roundedBorder)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(durationPresets, id: \.self) { months in
                            Button("\(months) mo") {
                                viewModel.setDurationPreset(months)
                            }
                            .buttonStyle(.bordered)
                            .tint(viewModel.warrantyDurationMonths == months ? AppConstants.Colors.vaultIndigo : .secondary)
                        }
                    }
                }

                if let error = viewModel.validationResult.warrantyDurationError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            if let expiryDate = viewModel.computedExpiryDate {
                HStack {
                    Text("Estimated Expiry")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(FormatHelper.formatDate(expiryDate))
                        .fontWeight(.medium)
                }
            }
        }
    }

    private var retailerSection: some View {
        Section("Retailer Information") {
            TextField("Retailer Name (Optional)", text: $viewModel.retailerName)
            TextField("Retailer Contact / Email / Phone", text: $viewModel.retailerContact)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    private var receiptSection: some View {
        Section("Receipt Image (Optional)") {
            PhotosPicker(
                selection: $viewModel.selectedPhotoItem,
                matching: .images
            ) {
                Label(
                    viewModel.receiptImageData == nil ? "Attach Receipt Photo" : "Replace Receipt Photo",
                    systemImage: "photo.on.rectangle.angled"
                )
            }

            if viewModel.isLoadingImage {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Loading receipt image...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else if let data = viewModel.receiptImageData, let uiImage = UIImage(data: data) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button("Remove Receipt Image", role: .destructive) {
                        viewModel.removeReceiptImage()
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private var notesSection: some View {
        Section("Additional Notes") {
            TextEditor(text: $viewModel.notes)
                .frame(minHeight: 90)
                .accessibilityLabel("Additional Notes")
        }
    }

    private func save() {
        let notificationsEnabled = authService.currentUser?.notificationsEnabled ?? false
        _ = viewModel.saveGadget(
            using: modelContext,
            notificationsEnabled: notificationsEnabled
        )
    }
}
