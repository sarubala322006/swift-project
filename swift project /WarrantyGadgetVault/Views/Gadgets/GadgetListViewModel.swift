import Foundation
import Observation

@MainActor
@Observable
final class GadgetListViewModel {
    var selectedStatusFilter: WarrantyStatus?
    var selectedCategoryFilter: GadgetCategory?

    func filteredGadgets(
        from gadgets: [Gadget],
        referenceDate: Date = .now
    ) -> [Gadget] {
        GadgetService.filterGadgets(
            gadgets,
            searchQuery: "",
            category: selectedCategoryFilter,
            status: selectedStatusFilter,
            referenceDate: referenceDate
        )
    }

    var hasActiveFilters: Bool {
        selectedStatusFilter != nil || selectedCategoryFilter != nil
    }

    func clearFilters() {
        selectedStatusFilter = nil
        selectedCategoryFilter = nil
    }
}
