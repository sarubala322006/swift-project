import Observation
import SwiftUI

enum AppTab: Hashable, CaseIterable {
    case dashboard
    case gadgets
    case search
    case settings

    var title: String {
        switch self {
        case .dashboard:
            return "Dashboard"
        case .gadgets:
            return "Gadgets"
        case .search:
            return "Search"
        case .settings:
            return "Settings"
        }
    }

    var sfSymbol: String {
        switch self {
        case .dashboard:
            return "rectangle.grid.2x2.fill"
        case .gadgets:
            return "laptopcomputer.and.iphone"
        case .search:
            return "magnifyingglass"
        case .settings:
            return "gearshape.fill"
        }
    }
}

@MainActor
@Observable
final class AppCoordinator {
    var selectedTab: AppTab = .dashboard
    var isPresentingAddGadget: Bool = false
    var gadgetListStatusFilter: WarrantyStatus? = nil

    var dashboardPath = NavigationPath()
    var gadgetsPath = NavigationPath()
    var searchPath = NavigationPath()

    func openAddGadget() {
        isPresentingAddGadget = true
    }

    func openAllGadgets(statusFilter: WarrantyStatus? = nil) {
        gadgetListStatusFilter = statusFilter
        selectedTab = .gadgets
    }

    func openSearch() {
        selectedTab = .search
    }

    func navigateToGadgetDetail(_ gadgetID: UUID, from tab: AppTab? = nil) {
        let targetTab = tab ?? selectedTab
        switch targetTab {
        case .dashboard:
            dashboardPath.append(gadgetID)
        case .gadgets:
            gadgetsPath.append(gadgetID)
        case .search:
            searchPath.append(gadgetID)
        case .settings:
            break
        }
    }

    func resetNavigation() {
        dashboardPath = NavigationPath()
        gadgetsPath = NavigationPath()
        searchPath = NavigationPath()
        gadgetListStatusFilter = nil
        selectedTab = .dashboard
    }
}
