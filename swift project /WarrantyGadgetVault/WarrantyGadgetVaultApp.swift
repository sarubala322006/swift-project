import SwiftData
import SwiftUI

@main
struct WarrantyGadgetVaultApp: App {
    @State private var authService = AuthenticationService()
    @State private var coordinator = AppCoordinator()

    private let modelContainer: ModelContainer = PersistenceController.shared.container

    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environment(authService)
                .environment(coordinator)
        }
        .modelContainer(modelContainer)
    }
}

private struct RootContainerView: View {
    @Environment(AuthenticationService.self) private var authService
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        @Bindable var bindableCoordinator = coordinator

        Group {
            if authService.isAuthenticated {
                TabView(selection: $bindableCoordinator.selectedTab) {
                    DashboardView()
                        .tabItem {
                            Label(AppTab.dashboard.title, systemImage: AppTab.dashboard.sfSymbol)
                        }
                        .tag(AppTab.dashboard)

                    GadgetListView()
                        .tabItem {
                            Label(AppTab.gadgets.title, systemImage: AppTab.gadgets.sfSymbol)
                        }
                        .tag(AppTab.gadgets)

                    SearchView()
                        .tabItem {
                            Label(AppTab.search.title, systemImage: AppTab.search.sfSymbol)
                        }
                        .tag(AppTab.search)

                    SettingsView()
                        .tabItem {
                            Label(AppTab.settings.title, systemImage: AppTab.settings.sfSymbol)
                        }
                        .tag(AppTab.settings)
                }
                .tint(AppConstants.Colors.vaultIndigo)
                .sheet(isPresented: $bindableCoordinator.isPresentingAddGadget) {
                    AddGadgetView()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                LoginView(viewModel: LoginViewModel(authService: authService))
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: authService.isAuthenticated)
    }
}
