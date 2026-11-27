import SwiftData
import SwiftUI

struct DashboardView: View {
    @Query(sort: \Gadget.createdAt, order: .reverse) private var gadgets: [Gadget]
    @Environment(AppCoordinator.self) private var coordinator
    @Environment(AuthenticationService.self) private var authService

    @State private var viewModel = DashboardViewModel()
    private let receiptStore = ReceiptImageStore()

    private let gridColumns = [
        GridItem(.flexible(), spacing: AppConstants.Layout.cardSpacing),
        GridItem(.flexible(), spacing: AppConstants.Layout.cardSpacing)
    ]

    var body: some View {
        @Bindable var bindableCoordinator = coordinator

        NavigationStack(path: $bindableCoordinator.dashboardPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: AppConstants.Layout.sectionSpacing) {
                    welcomeHeader
                    searchQuickButton
                    summaryGrid
                    quickActionsSection
                    recentGadgetsSection
                }
                .padding(.horizontal, AppConstants.Layout.standardPadding)
                .padding(.top, 8)
                .padding(.bottom, 88)
            }
            .background(AppConstants.Colors.groupedBackground.ignoresSafeArea())
            .navigationTitle("Vault Overview")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        coordinator.openAddGadget()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Quick Add Gadget")
                }
            }
            .navigationDestination(for: UUID.self) { gadgetID in
                if let gadget = gadgets.first(where: { $0.id == gadgetID }) {
                    GadgetDetailView(gadget: gadget)
                } else {
                    EmptyStateView(
                        systemImage: "questionmark.folder",
                        title: "Gadget Not Found",
                        message: "This gadget record may have been deleted."
                    )
                }
            }
            .overlay(alignment: .bottomTrailing) {
                Button {
                    coordinator.openAddGadget()
                } label: {
                    Label("Add Gadget", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(AppConstants.Colors.vaultIndigo, in: Capsule())
                        .shadow(color: AppConstants.Colors.vaultIndigo.opacity(0.35), radius: 10, x: 0, y: 5)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 16)
                .accessibilityLabel("Add New Gadget")
            }
        }
    }

    private var welcomeHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(viewModel.greeting(for: authService.currentUser))
                .font(.title2.bold())

            Text("Track warranties, receipts, and service history at a glance.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var searchQuickButton: some View {
        Button {
            coordinator.openSearch()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                Text("Search by product, brand, or serial number...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.smallCornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppConstants.Layout.smallCornerRadius, style: .continuous)
                    .stroke(AppConstants.Colors.subtleBorder, lineWidth: 0.75)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Search Gadgets")
    }

    private var summaryGrid: some View {
        let stats = viewModel.statistics(for: gadgets)

        return LazyVGrid(columns: gridColumns, spacing: AppConstants.Layout.cardSpacing) {
            SummaryCard(
                title: "Total Gadgets",
                count: stats.totalGadgets,
                systemImage: "shippingbox.fill",
                tintColor: AppConstants.Colors.vaultIndigo
            ) {
                coordinator.openAllGadgets(statusFilter: nil)
            }

            SummaryCard(
                title: "Active Warranties",
                count: stats.activeWarranties,
                systemImage: WarrantyStatus.active.sfSymbol,
                tintColor: WarrantyStatus.active.color
            ) {
                coordinator.openAllGadgets(statusFilter: .active)
            }

            SummaryCard(
                title: "Expiring Soon",
                count: stats.expiringSoonWarranties,
                systemImage: WarrantyStatus.expiringSoon.sfSymbol,
                tintColor: WarrantyStatus.expiringSoon.color
            ) {
                coordinator.openAllGadgets(statusFilter: .expiringSoon)
            }

            SummaryCard(
                title: "Expired",
                count: stats.expiredWarranties,
                systemImage: WarrantyStatus.expired.sfSymbol,
                tintColor: WarrantyStatus.expired.color
            ) {
                coordinator.openAllGadgets(statusFilter: .expired)
            }
        }
    }

    private var quickActionsSection: some View {
        HStack(spacing: 12) {
            PrimaryButton(
                title: "Quick Add Gadget",
                systemImage: "plus.circle.fill"
            ) {
                coordinator.openAddGadget()
            }

            PrimaryButton(
                title: "View All",
                systemImage: "list.bullet.rectangle",
                variant: .secondary
            ) {
                coordinator.openAllGadgets(statusFilter: nil)
            }
        }
    }

    private var recentGadgetsSection: some View {
        let recent = viewModel.recentGadgets(from: gadgets)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recently Added Gadgets")
                    .font(.headline)

                Spacer()

                if !gadgets.isEmpty {
                    Button("See All") {
                        coordinator.openAllGadgets(statusFilter: nil)
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }

            if recent.isEmpty {
                EmptyStateView(
                    systemImage: "shield.lefthalf.filled",
                    title: "No Gadgets Registered Yet",
                    message: "Add your first phone, laptop, appliance, or audio device to start tracking warranty coverage.",
                    actionTitle: "Register First Gadget"
                ) {
                    coordinator.openAddGadget()
                }
                .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous))
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(recent) { gadget in
                        NavigationLink(value: gadget.id) {
                            RecentGadgetCard(
                                gadget: gadget,
                                receiptThumbnail: receiptStore.loadImage(fileName: gadget.receiptImageFileName)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
