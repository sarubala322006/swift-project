import SwiftData
import SwiftUI

struct SearchView: View {
    @Query(sort: \Gadget.createdAt, order: .reverse) private var gadgets: [Gadget]
    @Environment(AppCoordinator.self) private var coordinator

    @State private var viewModel = SearchViewModel()
    private let receiptStore = ReceiptImageStore()

    var body: some View {
        @Bindable var bindableCoordinator = coordinator
        let filteredGadgets = viewModel.results(from: gadgets)

        NavigationStack(path: $bindableCoordinator.searchPath) {
            VStack(spacing: 0) {
                filtersSection

                Group {
                    if gadgets.isEmpty {
                        ScrollView {
                            EmptyStateView(
                                systemImage: "magnifyingglass",
                                title: "Nothing to Search Yet",
                                message: "Add gadgets to your vault first, then search by product name, brand, or serial number.",
                                actionTitle: "Add Gadget"
                            ) {
                                coordinator.openAddGadget()
                            }
                            .padding(.top, 48)
                        }
                    } else if filteredGadgets.isEmpty {
                        ScrollView {
                            EmptyStateView(
                                systemImage: "doc.text.magnifyingglass",
                                title: "No Matching Gadgets",
                                message: "Try adjusting your search query or clearing your active category and warranty status filters.",
                                actionTitle: "Clear Filters"
                            ) {
                                viewModel.clearFilters()
                            }
                            .padding(.top, 48)
                        }
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                HStack {
                                    Text("\(filteredGadgets.count) \(filteredGadgets.count == 1 ? "result" : "results")")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                }
                                .padding(.horizontal, 4)

                                ForEach(filteredGadgets) { gadget in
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
                            .padding(.top, 8)
                            .padding(.bottom, 24)
                        }
                    }
                }
            }
            .background(AppConstants.Colors.groupedBackground.ignoresSafeArea())
            .navigationTitle("Search Vault")
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Product, brand, or serial number"
            )
            .toolbar {
                if viewModel.hasActiveFilters {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear") {
                            viewModel.clearFilters()
                        }
                    }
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
        }
    }

    private var filtersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(
                        title: "All Categories",
                        isSelected: viewModel.selectedCategory == nil
                    ) {
                        viewModel.selectedCategory = nil
                    }

                    ForEach(GadgetCategory.allCases) { category in
                        filterChip(
                            title: category.displayName,
                            systemImage: category.sfSymbol,
                            isSelected: viewModel.selectedCategory == category
                        ) {
                            viewModel.selectedCategory = category
                        }
                    }
                }
                .padding(.horizontal, AppConstants.Layout.standardPadding)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(
                        title: "All Statuses",
                        isSelected: viewModel.selectedStatus == nil
                    ) {
                        viewModel.selectedStatus = nil
                    }

                    ForEach(WarrantyStatus.allCases) { status in
                        filterChip(
                            title: status.title,
                            systemImage: status.sfSymbol,
                            tint: status.color,
                            isSelected: viewModel.selectedStatus == status
                        ) {
                            viewModel.selectedStatus = status
                        }
                    }
                }
                .padding(.horizontal, AppConstants.Layout.standardPadding)
            }
        }
        .padding(.vertical, 10)
        .background(AppConstants.Colors.groupedBackground)
    }

    private func filterChip(
        title: String,
        systemImage: String? = nil,
        tint: Color = AppConstants.Colors.vaultIndigo,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                action()
            }
        } label: {
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption)
                }
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(
                isSelected ? tint : AppConstants.Colors.cardBackground,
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
