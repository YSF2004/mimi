import SwiftUI
import MimiCore

@main
struct MimiApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(\.mealRepository, LocalMealRepository())
                .tint(Color.mimiAccent)
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.selectedTab) {
            NavigationStack {
                TonightView()
                    .withMealDetailDestination()
            }
            .tabItem { Label("Tonight", systemImage: "fork.knife") }
            .tag(AppTab.tonight)

            NavigationStack {
                DiscoverView()
                    .withMealDetailDestination()
            }
            .tabItem { Label("Browse", systemImage: "magnifyingglass") }
            .tag(AppTab.browse)

            NavigationStack {
                GroceryListView()
                    .withMealDetailDestination()
            }
            .tabItem { Label("List", systemImage: "list.bullet") }
            .tag(AppTab.list)

            NavigationStack {
                SavedView()
                    .withMealDetailDestination()
            }
            .tabItem { Label("Saved", systemImage: "heart") }
            .tag(AppTab.saved)
        }
    }
}

extension View {
    /// Meal pages and the full comparison can be pushed from any tab.
    func withMealDetailDestination() -> some View {
        navigationDestination(for: CompareRoute.self) { route in
            CompareView(originalId: route.originalId)
        }
        .navigationDestination(for: MealRoute.self) { route in
            MealDetailView(mealId: route.mealId)
        }
    }

    /// Cream page background, and a white tab bar with the hairline the design uses.
    func mimiScreen() -> some View {
        background(Color.mimiBg.ignoresSafeArea())
            .toolbarBackground(Color.mimiSurface, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarBackground(Color.mimiBg, for: .navigationBar)
    }
}
