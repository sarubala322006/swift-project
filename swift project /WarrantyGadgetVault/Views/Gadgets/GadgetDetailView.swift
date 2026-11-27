import SwiftData
import SwiftUI

struct GadgetDetailView: View {
    let gadget: Gadget

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var viewModel = GadgetDetailViewModel()
    @State private var copiedSerial = false

    private var status: WarrantyStatus {
        gadget.warrantyStatus()
    }

    private var daysRemaining: Int {
        gadget.daysRemaining()
    }

    private var receiptImage: UIImage? {
        viewModel.receiptImage(for: gadget)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppConstants.Layout.sectionSpacing) {
                headerCard
                warrantySection
                productAndRetailerSection
                receiptSection
                notesSection
                serviceRecordsSection
                actionButtonsSection
            }
            .padding(AppConstants.Layout.standardPadding)
        }
        .background(AppConstants.Colors.groupedBackground.ignoresSafeArea())
        .navigationTitle(gadget.productName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    viewModel.showEditSheet = true
                }
            }
        }
        .sheet(isPresented: $viewModel.showEditSheet) {
            EditGadgetView(gadget: gadget)
        }
        .sheet(isPresented: $viewModel.showAddServiceSheet) {
            AddServiceRecordSheet(gadget: gadget) { date, provider, issue, resolution, cost in
                viewModel.addServiceRecord(
                    to: gadget,
                    serviceDate: date,
                    provider: provider,
                    issue: issue,
                    resolution: resolution,
                    cost: cost,
                    using: modelContext
                )
            }
        }
        .sheet(isPresented: $viewModel.showFullReceipt) {
            if let receiptImage {
                NavigationStack {
                    ScrollView([.horizontal, .vertical]) {
                        Image(uiImage: receiptImage)
                            .resizable()
                            .scaledToFit()
                            .padding()
                    }
                    .navigationTitle("Receipt")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                viewModel.showFullReceipt = false
                            }
                        }
                    }
                }
            }
        }
        .alert("Delete Gadget?", isPresented: $viewModel.showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if viewModel.deleteGadget(gadget, using: modelContext) {
                    dismiss()
                }
            }
        } message: {
            Text("Are you sure you want to delete \(gadget.productName)? This also removes its service records and stored receipt image.")
        }
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var headerCard: some View {
        HStack(spacing: 16) {
            if let receiptImage {
                Image(uiImage: receiptImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(gadget.category.accentColor.opacity(0.15))
                        .frame(width: 72, height: 72)

                    Image(systemName: gadget.category.sfSymbol)
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(gadget.category.accentColor)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(gadget.productName)
                    .font(.title3.bold())

                Text("\(gadget.brand) • \(gadget.category.displayName)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                StatusBadge(
                    status: status,
                    detailText: "\(status.title) • \(FormatHelper.formatRemainingDays(daysRemaining))"
                )
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous))
    }

    private var warrantySection: some View {
        detailCard(title: "Warranty Coverage") {
            detailRow(label: "Purchase Date", value: FormatHelper.formatDate(gadget.purchaseDate))
            Divider()
            detailRow(label: "Warranty Duration", value: FormatHelper.formatWarrantyDuration(months: gadget.warrantyDurationMonths))
            Divider()
            detailRow(label: "Expiry Date", value: FormatHelper.formatDate(gadget.warrantyExpiryDate))
            Divider()
            detailRow(label: "Time Remaining", value: FormatHelper.formatRemainingDays(daysRemaining))
        }
    }

    private var productAndRetailerSection: some View {
        detailCard(title: "Identification & Retailer") {
            HStack {
                Text("Serial Number")
                    .foregroundStyle(.secondary)
                Spacer()
                if gadget.serialNumber.isEmpty {
                    Text("Not provided")
                        .foregroundStyle(.tertiary)
                } else {
                    HStack(spacing: 8) {
                        Text(gadget.serialNumber)
                            .fontWeight(.medium)
                            .textSelection(.enabled)

                        Button {
                            UIPasteboard.general.string = gadget.serialNumber
                            copiedSerial = true
                        } label: {
                            Image(systemName: copiedSerial ? "checkmark" : "doc.on.doc")
                                .font(.caption)
                        }
                        .accessibilityLabel("Copy serial number")
                    }
                }
            }
            .font(.subheadline)

            Divider()
            detailRow(
                label: "Retailer Name",
                value: gadget.retailerName.isEmpty ? "Not provided" : gadget.retailerName,
                isPlaceholder: gadget.retailerName.isEmpty
            )
            Divider()
            detailRow(
                label: "Retailer Contact",
                value: gadget.retailerContact.isEmpty ? "Not provided" : gadget.retailerContact,
                isPlaceholder: gadget.retailerContact.isEmpty
            )
        }
    }

    @ViewBuilder
    private var receiptSection: some View {
        detailCard(title: "Purchase Receipt") {
            if let receiptImage {
                Button {
                    viewModel.showFullReceipt = true
                } label: {
                    VStack(spacing: 8) {
                        Image(uiImage: receiptImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Label("Tap to view full receipt", systemImage: "arrow.up.left.and.arrow.down.right")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppConstants.Colors.vaultIndigo)
                    }
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "doc.text.image")
                        .foregroundStyle(.secondary)
                    Text("No receipt image attached. Tap Edit to upload one.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var notesSection: some View {
        detailCard(title: "Notes") {
            if gadget.notes.isEmpty {
                Text("No additional notes recorded.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text(gadget.notes)
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var serviceRecordsSection: some View {
        let sortedRecords = gadget.serviceRecords.sorted { $0.serviceDate > $1.serviceDate }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Service Records")
                    .font(.headline)
                Spacer()
                Button {
                    viewModel.showAddServiceSheet = true
                } label: {
                    Label("Add Service", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                }
            }

            if sortedRecords.isEmpty {
                Text("No repair or maintenance history logged yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous))
            } else {
                VStack(spacing: 10) {
                    ForEach(sortedRecords) { record in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(record.serviceProvider)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text(FormatHelper.formatShortDate(record.serviceDate))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Text(record.issueDescription)
                                .font(.subheadline)

                            if !record.resolutionNotes.isEmpty {
                                Text(record.resolutionNotes)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            HStack {
                                Text("Cost: \(FormatHelper.formatCurrency(record.cost))")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button(role: .destructive) {
                                    viewModel.deleteServiceRecord(record, from: gadget, using: modelContext)
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                        .font(.caption)
                                }
                            }
                            .padding(.top, 2)
                        }
                        .padding(14)
                        .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.smallCornerRadius, style: .continuous))
                    }
                }
            }
        }
    }

    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            PrimaryButton(
                title: "Edit Gadget & Warranty",
                systemImage: "pencil"
            ) {
                viewModel.showEditSheet = true
            }

            PrimaryButton(
                title: "Delete Gadget",
                systemImage: "trash.fill",
                variant: .destructive
            ) {
                viewModel.showDeleteConfirmation = true
            }
        }
        .padding(.top, 4)
    }

    private func detailCard<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)

            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous))
        }
    }

    private func detailRow(label: String, value: String, isPlaceholder: Bool = false) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(isPlaceholder ? .tertiary : .primary)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}

private struct AddServiceRecordSheet: View {
    let gadget: Gadget
    let onSave: (Date, String, String, String, Double) -> Bool

    @Environment(\.dismiss) private var dismiss

    @State private var serviceDate: Date = .now
    @State private var serviceProvider: String = ""
    @State private var issueDescription: String = ""
    @State private var resolutionNotes: String = ""
    @State private var costText: String = "0"
    @State private var validationError: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Service Details for \(gadget.productName)") {
                    DatePicker("Service Date", selection: $serviceDate, displayedComponents: .date)
                    TextField("Service Provider *", text: $serviceProvider)
                    TextField("Issue / Maintenance Description *", text: $issueDescription)
                    TextField("Resolution Notes (Optional)", text: $resolutionNotes)
                    TextField("Cost", text: $costText)
                        .keyboardType(.decimalPad)
                }

                if let validationError {
                    Section {
                        Text(validationError)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add Service Record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cost = Double(costText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
                        if let error = ValidationHelper.validateServiceRecord(
                            serviceProvider: serviceProvider,
                            issueDescription: issueDescription,
                            cost: cost
                        ) {
                            validationError = error
                            return
                        }
                        if onSave(serviceDate, serviceProvider, issueDescription, resolutionNotes, cost) {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
