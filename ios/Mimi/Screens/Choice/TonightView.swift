import SwiftUI
import MimiCore

/// Choice: a full-screen feed of dinners, one dish per page with what it costs a serving, starting on
/// today's pick (the one the widget and the 5pm reminder name). Swipe up for another, tap for the dish.
struct TonightView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var onScreen = false

    @State private var position: String?
    @State private var toast: Toast?
    @State private var openMeal: MealRoute?
    @State private var showHint = false
    /// The feed's order for this visit. Re-sorted when preferences or the day change,
    /// never mid-scroll, so a page doesn't jump while you're looking at it.
    @State private var frozen: [Meal]?
    /// When the current page came on screen: a quick swipe past is a "not tonight".
    @State private var enteredAt = Date.now
    /// Height of the tab bar and home indicator. Pages fill the whole screen, so their buttons
    /// are lifted by this much to sit above the tab bar.
    @State private var bottomInset: CGFloat = 0

    /// Today's pick first, then every other pick in the order that suits this person best.
    private func feed() -> [Meal] {
        let rotation = appState.dailyMeals
        guard !rotation.isEmpty else { return [] }
        let start = tonightsIndex(count: rotation.count, on: .now, from: appState.firstDay)
        let ordered = Array(rotation[start...] + rotation[..<start])
        return [ordered[0]] + personalized(Array(ordered.dropFirst()), by: appState.taste)
    }

    var body: some View {
        feedScreen
    }

    private var feedScreen: some View {
        let picks = frozen ?? feed()
        let atEnd = position == Self.endId
        let current = atEnd ? max(picks.count - 1, 0) : (picks.firstIndex { pageId($0) == position } ?? 0)

        return ZStack(alignment: .top) {
            if picks.isEmpty {
                EmptyStateView(
                    title: "Nothing to pick today",
                    message: "Your skip list rules out every meal Mimi picks. Skip fewer foods to open more.",
                    actionTitle: "Edit foods to skip",
                    action: { router.open(.preferences) },
                    art: "empty-plate"
                )
                .padding(.top, 120)
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(picks.enumerated()), id: \.element.id) { offset, meal in
                            page(meal, total: picks.count, number: offset + 1)
                                .padding(.bottom, bottomInset)
                                .containerRelativeFrame([.horizontal, .vertical])
                                .id(pageId(meal))
                        }
                        FeedEndCard(
                            onBrowse: { router.show(.browse) },
                            onRestart: { withAnimation(Motion.settle) { position = picks.first.map(pageId) } }
                        )
                        .padding(.bottom, bottomInset)
                        .containerRelativeFrame([.horizontal, .vertical])
                        .id(Self.endId)
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $position)
                .scrollIndicators(.hidden)
                .ignoresSafeArea()
                .background {
                    GeometryReader { geo in
                        Color.clear
                            .onAppear { bottomInset = geo.safeAreaInsets.bottom }
                            .onChange(of: geo.safeAreaInsets.bottom) { _, inset in bottomInset = inset }
                    }
                }
            }

            topBar

            if !picks.isEmpty {
                FeedProgress(index: atEnd ? picks.count - 1 : current, total: picks.count)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .padding(.trailing, 6)
                    .allowsHitTesting(false)
            }

            if showHint {
                hintPill
                    .padding(.top, 150)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        // The tab bar turns espresso while this dark page is on screen, so the food runs to the
        // bottom edge. (Set through MimiAppearance: a toolbarBackground here would drop the brand's
        // tab fonts and colors.)
        .onAppear {
            onScreen = true
            syncTabBar()
        }
        .onDisappear {
            onScreen = false
            syncTabBar()
        }
        .onChange(of: router.tab) { syncTabBar() }
        .navigationDestination(item: $openMeal) { MealDetailView(mealId: $0.mealId).zoomDestination("choice-\($0.mealId)") }
        .onChange(of: position) { old, new in
            if new != nil { dismissHint() }
            learnFromDwell(leaving: old, picks: picks)
        }
        .task(id: feedKey) { frozen = feed() }
        // Re-runs when setup finishes, so the hint isn't shown behind the setup screen.
        .task(id: appState.preferences != nil) { await runHint() }
        .sensoryFeedback(.selection, trigger: position)
        .sensoryFeedback(.success, trigger: appState.chosenMealId) { _, new in new != nil }
        .toast($toast)
    }

    private static let endId = "end-of-feed"

    /// What should re-sort the feed. Taste isn't in it: that waits for the next visit.
    private var feedKey: String {
        let day = Calendar.current.startOfDay(for: .now).timeIntervalSince1970
        return "\(appState.effectivePreferences.hashValue)-\(appState.pantry.hashValue)-\(appState.pricesVersion)-\(day)"
    }

    /// Under a second and a half on a page is a skip; lingering over six seconds is interest.
    private func learnFromDwell(leaving id: String?, picks: [Meal]) {
        defer { enteredAt = .now }
        guard let id, let meal = picks.first(where: { pageId($0) == id }) else { return }
        let dwell = Date.now.timeIntervalSince(enteredAt)
        if dwell < 1.5 {
            appState.noteTaste(.skipped, mealId: meal.id)
        } else if dwell > 6 {
            appState.noteTaste(.lingered, mealId: meal.id)
        }
    }

    private func pageId(_ meal: Meal) -> String { meal.id }

    // MARK: Top bar

    private var topBar: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(spacing: Space.md) {
                // The same name as the tab and the widget: the pick.
                Text("Today’s pick")
                    .font(MimiFont.serif(24, relativeTo: .title2))
                    .foregroundStyle(Color.mimiOnDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.sm)
                settingsButton
            }
        }
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.xs)
        .background(alignment: .top) {
            // Keeps the clock and the title legible over bright photos.
            LinearGradient(colors: [Color.mimiSurfaceInverse.opacity(0.7), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 190)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
        }
    }

    /// Settings: everything set once and left alone.
    private var settingsButton: some View {
        Button { router.open(.settings) } label: {
            Image(systemName: "gearshape")
                .symbolSize(18, weight: .semibold)
                .foregroundStyle(Color.mimiOnDark)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityLabel("Settings")
    }

    // MARK: A page

    private func page(_ meal: Meal, total: Int, number: Int) -> some View {
        FeedPage(
            meal: meal,
            // The words step aside while the dish is open, so only the photo zooms into it (no
            // price and name shown twice in the crossfade), and rise again on the way back.
            isActive: openMeal == nil && (position == pageId(meal) || (position == nil && number == 1)),
            isOnList: appState.chosenMealId == meal.id,
            onOpen: {
                appState.noteTaste(.opened, mealId: meal.id)
                openMeal = MealRoute(mealId: meal.id)
            },
            onChoose: { commit(meal) },
            onOpenList: { router.open(.list, zoomingFrom: FeedPage.listZoomId(meal)) }
        )
        .accessibilityAction(named: "Next meal") { step(by: 1, total: total, from: number - 1) }
        .accessibilityAction(named: "Previous meal") { step(by: -1, total: total, from: number - 1) }
    }

    private func step(by delta: Int, total: Int, from index: Int) {
        let picks = frozen ?? feed()
        guard let target = picks[safe: index + delta] else { return }
        withAnimation(Motion.settle) { position = pageId(target) }
    }

    // MARK: Actions

    /// Make my list: the list slides up over the feed, so you never lose your place.
    private func commit(_ meal: Meal) {
        dismissHint()
        SoundEffects.shared.play(.print)
        router.listMade(offerReminder: appState.choose(meal.id), zoomingFrom: FeedPage.listZoomId(meal))
    }

    // MARK: First-run hint

    /// Tapping the tip puts it away early.
    private var hintPill: some View {
        Button(action: dismissHint) {
            HStack(spacing: Space.sm) {
                Image(systemName: "hand.point.up.left")
                    .symbolSize(15, weight: .semibold)
                    .accessibilityHidden(true)
                Text("Swipe up for another meal.")
                    .mimiText(.label)
            }
            .foregroundStyle(Color.mimiOnDark)
            .padding(.horizontal, Space.lg)
            .padding(.vertical, Space.sm)
            .background(Color.mimiSurfaceInverse.opacity(0.8), in: Capsule())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityHint("Hides this tip")
        .frame(maxWidth: .infinity)
    }

    private func runHint() async {
        guard appState.preferences != nil, !appState.swipeHintSeen else { return }
        try? await Task.sleep(for: .milliseconds(700))
        withAnimation(Motion.settle) { showHint = true }
        try? await Task.sleep(for: .seconds(5))
        dismissHint()
    }

    private func dismissHint() {
        guard showHint || !appState.swipeHintSeen else { return }
        withAnimation(Motion.settle) { showHint = false }
        appState.swipeHintSeen = true
    }

    /// Espresso only while the pick is the page showing. Decided when the block runs, not when it
    /// was queued: switching tabs could leave a late "dark" behind, and the bar stayed espresso on
    /// Browse and List.
    private func syncTabBar() {
        DispatchQueue.main.async { MimiAppearance.setTabBar(dark: onScreen && router.tab == .pick) }
    }
}
