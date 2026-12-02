import SwiftUI
import MimiCore

@main
struct MimiApp: App {
    @State private var appState = AppState()

    init() {
        MimiAppearance.apply()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(\.mealRepository, LocalMealRepository(meals: appState.meals, latency: .zero))
                .tint(Color.mimiAction)
                // Large text scales up to AX3. Past that, the receipt-style layouts stop
                // being readable rather than getting more readable.
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var appState
    @Namespace private var mealZoom

    /// Mimi's own tab icons: an outline when idle, filled when it's the tab you're on.
    private func tabLabel(_ title: String, icon: String, tab: AppTab) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(appState.selectedTab == tab ? "\(icon)-fill" : icon)
                .renderingMode(.template)
        }
    }

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.selectedTab) {
            NavigationStack {
                TonightView()
                    .withMealDetailDestination()
            }
            .tabItem { tabLabel("Tonight", icon: "tab-tonight", tab: .tonight) }
            .tag(AppTab.tonight)

            NavigationStack {
                DiscoverView()
                    .withMealDetailDestination()
            }
            .tabItem { tabLabel("Browse", icon: "tab-browse", tab: .browse) }
            .tag(AppTab.browse)

            NavigationStack {
                ListTabView()
                    .withMealDetailDestination()
            }
            .tabItem { tabLabel("List", icon: "tab-list", tab: .list) }
            .tag(AppTab.list)
        }
        .environment(\.mealZoomNamespace, mealZoom)
        .sensoryFeedback(.selection, trigger: appState.selectedTab)
        // Widget taps and links: mimi://tonight, mimi://week
        .onOpenURL { url in
            switch url.host {
            case "week":
                appState.listMode = .week
                appState.selectedTab = .list
            default:
                appState.selectedTab = .tonight
            }
        }
        .sheet(isPresented: $appState.showList, onDismiss: {
            if appState.pendingReminderOffer {
                appState.pendingReminderOffer = false
                appState.showReminderOffer = true
            }
        }) {
            NavigationStack {
                GroceryListView()
                    .withMealDetailDestination()
            }
            .toast($appState.swapToast) { appState.undoLastSwap() }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
            .environment(appState)
        }
        .fullScreenCover(isPresented: Binding(get: { appState.preferences == nil }, set: { _ in })) {
            OnboardingView(mode: .firstRun, initial: .standard)
                .environment(appState)
        }
        .sheet(isPresented: $appState.showPreferences) {
            OnboardingView(mode: .edit, initial: appState.effectivePreferences)
                .environment(appState)
        }
        .alert("Get tonight’s swap at 5pm?", isPresented: $appState.showReminderOffer) {
            Button("Remind me") { Task { await TonightReminder.enable() } }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("One reminder a day. You can turn it off in Settings anytime.")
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
                .modifier(MealZoomDestination(mealId: route.mealId))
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
