import SwiftData
import SwiftUI

struct GadgetListView: View {
    @Query(sort: \Gadget.createdAt, order: .reverse) private var gadgets: [Gadget]
    @Environment(AppCoordinator.self) private var coordinator

    @State private var viewModel = GadgetListViewModel()
    private let receiptStore = ReceiptImageStore()

    var body: some View {
        @Bindable var bindableCoordinator = coordinator
        let displayedGadgets = viewModel.filteredGadgets(from: gadgets)

        NavigationStack(path: $bindableCoordinator.gadgetsPath) {
            VStack(spacing: 0) {
                if !gadgets.isEmpty {
                    filterBar
                }

                Group {
                    if gadgets.isEmpty {
                        ScrollView {
                            EmptyStateView(
                                systemImage: "laptopcomputer.and.iphone",
                                title: "Your Gadget Vault Is Empty",
                                message: "Store purchase dates, serial numbers, receipts, and warranty durations in one secure place.",
                                actionTitle: "Add Your First Gadget"
                            ) {
                                coordinator.openAddGadget()
                            }
                            .padding(.top, 48)
                        }
                    } else if displayedGadgets.isEmpty {
                        ScrollView {
                            EmptyStateView(
                                systemImage: "line.3.horizontal.decrease.circle",
                                title: "No Matching Gadgets",
                                message: "No gadgets match the selected status filter.",
                                actionTitle: "Clear Filter"
                            ) {
                                viewModel.clearFilters()
                                coordinator.gadgetListStatusFilter = nil
                            }
                            .padding(.top, 48)
                        }
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(displayedGadgets) { gadget in
                                    NavigationLink(value: gadget.id) {
                                        GadgetRowView(
                                            gadget: gadget,
                                            receiptThumbnail: receiptStore.loadImage(fileName: gadget.receiptImageFileName)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, AppConstants.Layout.standardPadding)
                            .padding(.top, 12)
                            .padding(.bottom, 88)
                        }
                    }
                }
            }
            .background(AppConstants.Colors.groupedBackground.ignoresSafeArea())
            .navigationTitle("All Gadgets")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        coordinator.openAddGadget()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Add Gadget")
                }
            }
            .navigationDestination(for: UUID.self) { gadgetID in
                if let gadget = gadgets.first(where: { $0.id == gadgetID }) {
                    GadgetDetailView(gadget: gadget)
                } else {
                    EmptyStateView(
                        systemImage: "questionmark.folder",
                        title: "Gadget Not Found",
                        message: "This gadget record is no longer available."
                    )
                }
            }
            .onAppear {
                viewModel.selectedStatusFilter = coordinator.gadgetListStatusFilter
            }
            .onChange(of: coordinator.gadgetListStatusFilter) { _, newValue in
                viewModel.selectedStatusFilter = newValue
            }
            .overlay(alignment: .bottomTrailing) {
                if !gadgets.isEmpty {
                    Button {
                        coordinator.openAddGadget()
                    } label: {
                        Image(systemName: "plus")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(AppConstants.Colors.vaultIndigo, in: Circle())
                            .shadow(color: AppConstants.Colors.vaultIndigo.opacity(0.35), radius: 10, x: 0, y: 5)
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 16)
                    .accessibilityLabel("Add New Gadget")
                }
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                statusFilterChip(title: "All", status: nil)
                ForEach(WarrantyStatus.allCases) { status in
                    statusFilterChip(title: status.title, status: status)
                }
            }
            .padding(.horizontal, AppConstants.Layout.standardPadding)
            .padding(.vertical, 10)
        }
        .background(AppConstants.Colors.groupedBackground)
    }

    private func statusFilterChip(title: String, status: WarrantyStatus?) -> some View {
        let isSelected = viewModel.selectedStatusFilter == status
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.selectedStatusFilter = status
                coordinator.gadgetListStatusFilter = status
            }
        } label: {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? .white : .primary)
                .background(
                    isSelected ? AppConstants.Colors.vaultIndigo : AppConstants.Colors.cardBackground,
                    in: Capsule()
                )
                .overlay {
                    Capsule()
                        .stroke(isSelected ? Color.clear : AppConstants.Colors.subtleBorder, lineWidth: 0.75)
                }
        }
        .buttonStyle(.plain)
    }
}
