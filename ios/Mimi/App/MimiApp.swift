import SwiftUI
import MimiCore

@main
struct MimiApp: App {
    @State private var appState = AppState.shared
    @State private var router = Router.shared

    init() {
        MimiAppearance.apply()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(router)
                .environment(\.mealRepository, LocalMealRepository(meals: appState.meals, latency: .zero))
                // Ink for system controls (tabs, Done, Back, toggles): tomato is kept for the one
                // main action on each screen, so it always means "this one".
                .tint(Color.mimiInk)
                // Large text scales up to AX3. Past that, the receipt-style layouts stop
                // being readable rather than getting more readable.
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Namespace private var mealZoom
    @Environment(\.scenePhase) private var scenePhase
    #if DEBUG
    @State private var debugCook: Meal?
    @State private var debugWidgets = false
    @State private var debugActivity = false
    @State private var debugAbout = false
    /// The launch options apply once. The root appears again whenever a zoomed sheet closes, and
    /// -mimiFresh would otherwise wipe the list the person just made.
    @State private var debugApplied = false
    #endif

    /// The tab icons: an outline when idle, filled when it's the tab you're on. Templates, so the
    /// tab bar colours them (muted and ink, or cream on the pick's espresso bar).
    private func tabLabel(_ title: String, icon: String, tab: AppTab) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(router.tab == tab ? "\(icon)-fill" : icon)
        }
    }

    var body: some View {
        @Bindable var router = router

        TabView(selection: $router.tab) {
            NavigationStack {
                TonightView()
                    .withMealDetailDestination()
            }
            .tabItem { tabLabel("Pick", icon: "tab-pick", tab: .pick) }
            .tag(AppTab.pick)

            NavigationStack(path: $router.browsePath) {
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
            Task { await TonightReminder.refreshIfOn(meals: appState.dailyMeals, firstDay: appState.firstDay) }
        }
        .sensoryFeedback(.selection, trigger: router.tab)
        #if DEBUG
        // Screenshot hooks for design reviews (debug builds only), used by ios/verify/shoot.sh:
        // -mimiSkipOnboarding YES, -mimiTab browse|list, -mimiMeal <meal id>,
        // -mimiMute YES (no sound effects),
        // -mimiSwap tab|sheet|today|clear (today's pick on the list: on the List tab, in its sheet, or closed on Choice; clear undoes it),
        // -mimiCheck <n> (first n rows checked, see GroceryListView), -mimiCook <meal id> (cook mode),
        // -mimiOnboarding YES (first-run setup), -mimiSheet settings|about (Settings, or its About page, open),
        // -mimiPrices YES (Your prices, from the list), -mimiWidgets YES (every widget size, see WidgetGallery),
        // -mimiActivity YES (the shop's Live Activity in every state, see ActivityGallery),
        // -mimiRegion northeast|midwest|south|west|us (where prices are for), -mimiServings <1–8>,
        // -mimiFresh YES (no dinner picked, no list)
        .onAppear {
            guard !debugApplied else { return }
            debugApplied = true
            let defaults = UserDefaults.standard
            if defaults.bool(forKey: "mimiMute") { SoundEffects.shared.isEnabled = false }
            if appState.preferences == nil, defaults.bool(forKey: "mimiSkipOnboarding") {
                appState.preferences = .standard
            }
            switch defaults.string(forKey: "mimiTab") {
            case "browse": router.tab = .browse
            case "list": router.tab = .list
            default: break
            }
            if defaults.bool(forKey: "mimiFresh") { appState.chosenMealId = nil }
            if let meal = defaults.string(forKey: "mimiMeal") {
                router.tab = .browse
                router.browsePath.append(MealRoute(mealId: meal))
            }
            let servings = defaults.integer(forKey: "mimiServings")
            if (1...8).contains(servings) { appState.servings = servings }
            switch defaults.string(forKey: "mimiSwap") {
            case "clear":
                appState.chosenMealId = nil
            case let mode?:
                if let meal = appState.pick(on: .now) {
                    appState.choose(meal.id)
                    if mode == "sheet" { router.open(.list) }
                    if mode == "tab" { router.tab = .list }
                }
            case nil: break
            }
            if let id = defaults.string(forKey: "mimiCook") {
                debugCook = appState.meals.first { $0.id == id }
            }
            // Runs here, after onboarding is skipped, so the sheet isn't asked for under the
            // first-run cover (which is why it once opened nothing from the pick's own onAppear).
            switch defaults.string(forKey: "mimiSheet") {
            case "settings": router.open(.settings)
            case "about": debugAbout = true
            default: break
            }
            if defaults.bool(forKey: "mimiOnboarding") { appState.preferences = nil }
            if defaults.bool(forKey: "mimiWidgets") { debugWidgets = true }
            if defaults.bool(forKey: "mimiActivity") { debugActivity = true }
            if let region = defaults.string(forKey: "mimiRegion") {
                appState.priceRegion = PriceRegion(rawValue: region)
            }
        }
        .fullScreenCover(item: $debugCook) { CookModeView(meal: $0, servings: appState.servings).environment(appState).environment(router) }
        .fullScreenCover(isPresented: $debugWidgets) { WidgetGallery().environment(appState).environment(router) }
        .fullScreenCover(isPresented: $debugActivity) { ActivityGallery().environment(appState).environment(router) }
        .fullScreenCover(isPresented: $debugAbout) { NavigationStack { AboutView() }.environment(appState).environment(router) }
        #endif
        // Widget taps and links: mimi://tonight, and mimi://list from the shop on the Lock Screen.
        // Links from the widgets and the Live Activity: mimi://list, mimi://make-list, else the pick.
        .onOpenURL { url in
            switch url.host {
            case "list": router.show(.list)
            case "make-list": MakeListIntent.makeTodaysList()
            default: router.show(.pick)
            }
        }
        .sheet(item: $router.sheet, onDismiss: router.sheetDismissed) { sheet in
            AppSheetContent(sheet: sheet)
                .environment(\.mealZoomNamespace, mealZoom)
                .environment(appState)
                .environment(router)
        }
        .fullScreenCover(isPresented: Binding(get: { appState.preferences == nil }, set: { _ in })) {
            OnboardingView(mode: .firstRun, initial: .standard)
                .environment(appState)
                .environment(router)
        }
        .alert("Want today’s pick at 5pm?", isPresented: $router.showReminderOffer) {
            Button("Remind me") { Task { await TonightReminder.enable(meals: appState.dailyMeals, firstDay: appState.firstDay) } }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("One nudge a day, naming the dish. Turn it off in Settings anytime.")
        }
    }
}

extension View {
    /// The dish page can be pushed from any tab.
    func withMealDetailDestination() -> some View {
        navigationDestination(for: MealRoute.self) { route in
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
