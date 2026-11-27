import PhotosUI
import SwiftData
import SwiftUI

struct EditGadgetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthenticationService.self) private var authService

    @State private var viewModel: EditGadgetViewModel

    init(gadget: Gadget) {
        _viewModel = State(initialValue: EditGadgetViewModel(gadget: gadget))
    }

    var body: some View {
        NavigationStack {
            Form {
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

                    TextField("Serial Number", text: $viewModel.serialNumber)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }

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

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Warranty Duration (Months)")
                            Spacer()
                            TextField("12", text: $viewModel.warrantyDurationText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 72)
                                .textFieldStyle(.roundedBorder)
                        }
                        if let error = viewModel.validationResult.warrantyDurationError {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }

                    if let expiryDate = viewModel.computedExpiryDate {
                        HStack {
                            Text("Updated Expiry")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(FormatHelper.formatDate(expiryDate))
                                .fontWeight(.medium)
                        }
                    }
                }

                Section("Retailer Information") {
                    TextField("Retailer Name", text: $viewModel.retailerName)
                    TextField("Retailer Contact", text: $viewModel.retailerContact)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Receipt Image") {
                    PhotosPicker(
                        selection: $viewModel.selectedPhotoItem,
                        matching: .images
                    ) {
                        Label(
                            viewModel.displayedReceiptImage == nil ? "Attach Receipt Photo" : "Replace Receipt Photo",
                            systemImage: "photo.on.rectangle.angled"
                        )
                    }

                    if viewModel.isLoadingImage {
                        ProgressView("Updating image...")
                    } else if let image = viewModel.displayedReceiptImage {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 200)
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                            Button("Remove Receipt Image", role: .destructive) {
                                viewModel.removeReceipt()
                            }
                            .font(.subheadline)
                        }
                    }
                }

                Section("Notes") {
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 90)
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Edit Gadget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let notificationsEnabled = authService.currentUser?.notificationsEnabled ?? false
                        _ = viewModel.saveChanges(
                            using: modelContext,
                            notificationsEnabled: notificationsEnabled
                        )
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
            .alert("Changes Saved", isPresented: $viewModel.didSaveSuccessfully) {
                Button("Done") {
                    dismiss()
                }
            } message: {
                Text("\(viewModel.productName) has been updated.")
            }
        }
    }
}
