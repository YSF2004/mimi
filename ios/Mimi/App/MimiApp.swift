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
    @Environment(\.scenePhase) private var scenePhase
    @State private var browsePath = NavigationPath()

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

            NavigationStack(path: $browsePath) {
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
        // Each opening re-names the coming week's reminders (if they're on), so they always match
        // the person's current goal, skips, pantry and prices.
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            Task { await TonightReminder.refreshIfOn(pairs: appState.dailyPairs, firstDay: appState.firstDay) }
        }
        .sensoryFeedback(.selection, trigger: appState.selectedTab)
        #if DEBUG
        // Screenshot hooks for design reviews (debug builds only), used by ios/verify/shoot.sh:
        // -mimiSkipOnboarding YES, -mimiTab browse|list, -mimiListMode week|pantry, -mimiMeal <meal id>,
        // -mimiCompare <meal id> (that meal against its best swap), -mimiMute YES (no sound effects),
        // -mimiStamp <cents> (Tonight's after-Swap-it stamp, see TonightView)
        .onAppear {
            let defaults = UserDefaults.standard
            if defaults.bool(forKey: "mimiMute") { SoundEffects.shared.isEnabled = false }
            if appState.preferences == nil, defaults.bool(forKey: "mimiSkipOnboarding") {
                appState.preferences = .standard
            }
            switch defaults.string(forKey: "mimiTab") {
            case "browse": appState.selectedTab = .browse
            case "list": appState.selectedTab = .list
            default: break
            }
            switch defaults.string(forKey: "mimiListMode") {
            case "week": appState.listMode = .week
            case "pantry": appState.listMode = .pantry
            default: break
            }
            if let meal = defaults.string(forKey: "mimiMeal") {
                appState.selectedTab = .browse
                browsePath.append(MealRoute(mealId: meal))
            }
            if let original = defaults.string(forKey: "mimiCompare") {
                appState.selectedTab = .browse
                browsePath.append(CompareRoute(originalId: original))
            }
        }
        #endif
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
            Button("Remind me") { Task { await TonightReminder.enable(pairs: appState.dailyPairs, firstDay: appState.firstDay) } }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("One reminder a day, naming that night’s dish. You can turn it off in Settings anytime.")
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

    /// Cream page background. The tab and navigation bars come from MimiAppearance: setting a
    /// toolbarBackground here would replace that appearance and drop the brand's tab colors and fonts.
    func mimiScreen() -> some View {
        background(Color.mimiBg.ignoresSafeArea())
    }
}
