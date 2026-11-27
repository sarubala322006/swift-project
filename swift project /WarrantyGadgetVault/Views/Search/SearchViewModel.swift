import Foundation
import Observation

@MainActor
@Observable
final class SearchViewModel {
    var searchText: String = ""
    var selectedCategory: GadgetCategory? = nil
    var selectedStatus: WarrantyStatus? = nil

    var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        selectedCategory != nil ||
        selectedStatus != nil
    }

    func results(
        from gadgets: [Gadget],
        referenceDate: Date = .now
    ) -> [Gadget] {
        GadgetService.filterGadgets(
            gadgets,
            searchQuery: searchText,
            category: selectedCategory,
            status: selectedStatus,
            referenceDate: referenceDate
        )
    }

    func clearFilters() {
        searchText = ""
        selectedCategory = nil
        selectedStatus = nil
    }
}
