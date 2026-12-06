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
    #if DEBUG
    @State private var debugCook: Meal?
    @State private var debugWidgets = false
    #endif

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
            .tabItem { tabLabel("Choice", icon: "tab-tonight", tab: .tonight) }
            .tag(AppTab.tonight)

            NavigationStack(path: $browsePath) {
                DiscoverView()
                    .withMealDetailDestination()
            }
            .tabItem { tabLabel("Browse", icon: "tab-browse", tab: .browse) }
            .tag(AppTab.browse)

            NavigationStack {
                GroceryListView(showsHeader: false)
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
        // -mimiSkipOnboarding YES, -mimiTab browse|list, -mimiMeal <meal id>,
        // -mimiCompare <meal id> (that meal against its best swap), -mimiMute YES (no sound effects),
        // -mimiStamp <cents> (Tonight's after-Swap-it stamp, see TonightView),
        // -mimiSwap tab|sheet|today|clear (today's swap made: list on the List tab, in its sheet, or Choice's today view; clear undoes it),
        // -mimiCheck <n> (first n rows checked, see GroceryListView), -mimiCook <meal id> (cook mode),
        // -mimiOnboarding YES (first-run setup), -mimiSheet settings (see TonightView),
        // -mimiPrices YES (Your prices, from the list), -mimiWidgets YES (every widget size, see WidgetGallery),
        // -mimiRegion northeast|midwest|south|west|us (where prices are for), -mimiServings <1–8>,
        // -mimiFresh YES (no swap or cooking today: the loop starts over), -mimiCooked YES (today's dinner cooked)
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
            if defaults.bool(forKey: "mimiFresh") {
                for entry in appState.ledger.entries where Calendar.current.isDateInToday(entry.date) {
                    appState.ledger.remove(originalId: entry.originalId, swapId: entry.swapId, on: entry.date)
                }
                appState.cookedOn = nil
                appState.chosenMealId = nil
                appState.currentMealId = nil
            }
            if let meal = defaults.string(forKey: "mimiMeal") {
                appState.selectedTab = .browse
                browsePath.append(MealRoute(mealId: meal))
            }
            if let original = defaults.string(forKey: "mimiCompare") {
                appState.selectedTab = .browse
                browsePath.append(CompareRoute(originalId: original))
            }
            let servings = defaults.integer(forKey: "mimiServings")
            if (1...8).contains(servings) { appState.servings = servings }
            switch defaults.string(forKey: "mimiSwap") {
            case "clear":
                appState.chosenMealId = nil
                appState.currentMealId = nil
            case let mode?:
                if let pair = appState.pick(on: .now) {
                    appState.recordSwap(original: pair.original, swap: pair.swap)
                    appState.choose(pair.swap.id, comparedTo: pair.original.id)
                    appState.pendingReminderOffer = false
                    if mode != "sheet" {
                        appState.showList = false
                        appState.swapToast = nil
                        if mode == "tab" { appState.selectedTab = .list }
                    }
                }
            case nil: break
            }
            if defaults.bool(forKey: "mimiCooked"), appState.todaysSwap != nil { appState.cookedOn = .now }
            if let id = defaults.string(forKey: "mimiCook") {
                debugCook = appState.meals.first { $0.id == id }
            }
            if defaults.bool(forKey: "mimiOnboarding") { appState.preferences = nil }
            if defaults.bool(forKey: "mimiWidgets") { debugWidgets = true }
            if let region = defaults.string(forKey: "mimiRegion") {
                appState.priceRegion = PriceRegion(rawValue: region)
            }
        }
        .fullScreenCover(item: $debugCook) { CookModeView(meal: $0, servings: appState.servings).environment(appState) }
        .fullScreenCover(isPresented: $debugWidgets) { WidgetGallery().environment(appState) }
        #endif
        // Widget taps and links: mimi://tonight
        .onOpenURL { _ in appState.selectedTab = .tonight }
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
        .alert("Want today’s dinner at 5pm?", isPresented: $appState.showReminderOffer) {
            Button("Remind me") { Task { await TonightReminder.enable(pairs: appState.dailyPairs, firstDay: appState.firstDay) } }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("One nudge a day, naming the dish. Turn it off in Settings anytime.")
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
