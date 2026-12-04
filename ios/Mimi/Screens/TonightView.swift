import SwiftUI
import MimiCore

/// Tonight: a full-screen feed of swaps, one dish per page. Swipe up for another, double-tap to
/// save, tap the dish for its meal page. It starts on today's pick, the one the widget shows.
struct TonightView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Filter: String, CaseIterable, Identifiable {
        case forYou = "For you", quick = "Quick", protein = "High protein"
        var id: String { rawValue }
    }

    @State private var filter: Filter = .forYou
    @State private var position: String?
    @State private var toast: Toast?
    @State private var shareImages: [String: Image] = [:]
    @State private var compare: CompareRoute?
    @State private var openMeal: MealRoute?
    @State private var showAbout = false
    @State private var showMonth = false
    @State private var showTakeout = false
    @State private var showHint = false
    /// The "+$1.84 saved" stamp between tapping Swap it and the list opening.
    @State private var stamp: SavedStamp?
    @State private var stampLeaving = false
    /// The feed's order for this visit. Re-sorted when the filter, preferences or day change,
    /// never mid-scroll, so a page doesn't jump while you're looking at it.
    @State private var frozen: [SwapPair]?
    /// When the current page came on screen: a quick swipe past is a "not tonight".
    @State private var enteredAt = Date.now
    /// Height of the tab bar and home indicator. Pages fill the whole screen, so their buttons
    /// are lifted by this much to sit above the tab bar.
    @State private var bottomInset: CGFloat = 0

    private var dateLabel: String {
        Date.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day(.twoDigits)).uppercased()
    }

    /// All swaps, starting from today's pick, narrowed by the filter.
    private func feed() -> [SwapPair] {
        let pairs = swapPairs(appState.meals, preferences: appState.effectivePreferences, pantry: appState.pantry)
        guard !pairs.isEmpty else { return [] }
        let start = tonightsIndex(count: pairs.count, on: .now)
        // Each dish once, under the craving where it saves the most; today's pick stays first.
        let ordered = uniqueSwaps(Array(pairs[start...] + pairs[..<start]))
        switch filter {
        case .forYou: return personalized(ordered, by: appState.taste)
        case .quick: return ordered.filter { $0.swap.tags.contains(.quick) || $0.swap.timeMinutes <= 20 }
        case .protein: return ordered.filter { $0.swap.tags.contains(.highProtein) }
        }
    }

    var body: some View {
        let pairs = frozen ?? feed()
        let atEnd = position == Self.endId
        let current = atEnd ? max(pairs.count - 1, 0) : (pairs.firstIndex { pageId($0) == position } ?? 0)

        ZStack(alignment: .top) {
            if pairs.isEmpty {
                EmptyStateView(
                    title: filter == .forYou ? "No swaps tonight" : "Nothing \(filter.rawValue.lowercased()) tonight",
                    message: filter == .forYou
                        ? "Your foods to skip leave no cheaper swap that keeps the protein. Skipping fewer foods opens more options."
                        : "None of tonight's swaps fit this filter. Try For you.",
                    actionTitle: filter == .forYou ? "Edit foods to skip" : "Show all swaps",
                    action: { if filter == .forYou { appState.showPreferences = true } else { filter = .forYou } }
                )
                .padding(.top, 120)
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        // Keyed by the original: two cravings can share the same swap dish.
                        ForEach(Array(pairs.enumerated()), id: \.element.original.id) { offset, pair in
                            page(pair, total: pairs.count, number: offset + 1)
                                .padding(.bottom, bottomInset)
                                .containerRelativeFrame([.horizontal, .vertical])
                                .id(pageId(pair))
                        }
                        FeedEndCard(
                            summary: appState.ledger.summary(today: .now),
                            onBrowse: { appState.selectedTab = .browse },
                            onRestart: { withAnimation(.snappy) { position = pairs.first.map(pageId) } }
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

            topBar(number: current + 1, total: pairs.count, pair: atEnd ? nil : pairs[safe: current])

            if !pairs.isEmpty {
                FeedProgress(index: atEnd ? pairs.count - 1 : current, total: pairs.count)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .padding(.trailing, 6)
                    .allowsHitTesting(false)
            }

            if let stamp {
                SavedStampView(stamp: stamp, leaving: stampLeaving)
                    .transition(.opacity)
                    .zIndex(2)
            }

            if showHint {
                hintPill
                    .padding(.top, 150)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        // Tonight is set in espresso, so its tab bar is too; the other tabs keep the cream one.
        .toolbarBackground(Color.mimiSurfaceInverse, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .navigationDestination(item: $compare) { CompareView(originalId: $0.originalId) }
        .navigationDestination(item: $openMeal) { MealDetailView(mealId: $0.mealId) }
        .sheet(isPresented: $showAbout) { NavigationStack { AboutView() } }
        .sheet(isPresented: $showMonth) { NavigationStack { MonthReceiptView() } }
        .sheet(isPresented: $showTakeout) {
            NavigationStack { TakeoutView() }
                .presentationDetents([.medium])
        }
        .onChange(of: filter) { position = nil }
        .onChange(of: position) { old, new in
            if new != nil { dismissHint() }
            learnFromDwell(leaving: old, pairs: pairs)
        }
        .task(id: feedKey) { frozen = feed() }
        // Re-runs when setup finishes, so the hint isn't shown behind the setup screen.
        .task(id: appState.preferences != nil) { await runHint() }
        .task(id: "\(position ?? "")-\(appState.pricesVersion)") {
            if let pair = pairs[safe: current] { renderShareImage(pair) }
        }
        .sensoryFeedback(.selection, trigger: position)
        .sensoryFeedback(.success, trigger: appState.ledger.entries.count)
        .toast($toast)
    }

    private static let endId = "end-of-feed"

    /// What should re-sort the feed. Taste isn't in it: that waits for the next visit.
    private var feedKey: String {
        let day = Calendar.current.startOfDay(for: .now).timeIntervalSince1970
        return "\(filter.rawValue)-\(appState.effectivePreferences.hashValue)-\(appState.pantry.hashValue)-\(appState.pricesVersion)-\(day)"
    }

    /// Under a second and a half on a page is a skip; lingering over six seconds is interest.
    private func learnFromDwell(leaving id: String?, pairs: [SwapPair]) {
        defer { enteredAt = .now }
        guard let id, let pair = pairs.first(where: { pageId($0) == id }) else { return }
        let dwell = Date.now.timeIntervalSince(enteredAt)
        if dwell < 1.5 {
            appState.noteTaste(.skipped, mealId: pair.swap.id)
        } else if dwell > 6 {
            appState.noteTaste(.lingered, mealId: pair.swap.id)
        }
    }

    private func pageId(_ pair: SwapPair) -> String { "\(pair.original.id)>\(pair.swap.id)" }

    // MARK: Top bar

    private func topBar(number: Int, total: Int, pair: SwapPair?) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(spacing: Space.md) {
                Logo(size: 24, tone: .dark)
                Spacer(minLength: Space.sm)
                moreMenu(pair)
            }
            ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.lg) {
                ForEach(Filter.allCases) { option in
                    Button {
                        withAnimation(.snappy) { filter = option }
                    } label: {
                        Text(option.rawValue)
                            .font(.custom(filter == option ? "BricolageGrotesque-SemiBold" : "BricolageGrotesque-Medium", size: 15, relativeTo: .subheadline))
                            .foregroundStyle(Color.mimiOnDark.opacity(filter == option ? 1 : 0.6))
                            .padding(.bottom, 4)
                            .overlay(alignment: .bottom) {
                                if filter == option {
                                    Capsule().fill(Color.mimiOnDark).frame(height: 2.5)
                                }
                            }
                            .frame(minHeight: 36)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(filter == option ? [.isButton, .isSelected] : .isButton)
                }
            }
            }
            .scrollClipDisabled()
            // The filters sit over the photo with the dish's text below; past xxxLarge they run
            // into it.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.xs)
        .background(alignment: .top) {
            // Keeps the clock and filters legible over bright photos.
            LinearGradient(colors: [Color.mimiSurfaceInverse.opacity(0.7), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 190)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
        }
    }

    /// The one "…" menu on Tonight: this swap first, then settings and the rest.
    private func moreMenu(_ pair: SwapPair?) -> some View {
        Menu {
            if let pair {
                Section(pair.swap.name) {
                    Button("Keep \(pair.original.name) instead", systemImage: "arrow.uturn.backward") {
                        appState.noteTaste(.keptOriginal, mealId: pair.swap.id)
                        appState.choose(pair.original.id, comparedTo: pair.original.id)
                    }
                    Button("See the full comparison", systemImage: "list.bullet.rectangle") {
                        compare = CompareRoute(originalId: pair.original.id)
                    }
                    let planned = appState.weekPlan.contains(pair.swap.id)
                    Button { addToWeek(pair) } label: {
                        Label(planned ? "In this week’s plan" : "Add to this week",
                              image: planned ? MimiIcon.weekAdded.rawValue : MimiIcon.weekAdd.rawValue)
                    }
                    .disabled(planned)
                    let text = buildReceipt(original: pair.original, swap: pair.swap, dateLabel: dateLabel).shareText
                    if let image = shareImages[pageId(pair)] {
                        ShareLink(item: image, subject: Text("Tonight’s swap"), message: Text(text),
                                  preview: SharePreview("Tonight’s swap", image: image)) {
                            Label("Share this swap", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        ShareLink(item: text, subject: Text("Tonight’s swap")) {
                            Label("Share this swap", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            Button("How the feed works", systemImage: "hand.point.up.left") {
                withAnimation(.snappy) { showHint = true }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(5))
                    withAnimation(.snappy) { showHint = false }
                }
            }
            Button { appState.showPreferences = true } label: { Label("Goal and foods to skip", systemImage: "slider.horizontal.3") }
            Button { showTakeout = true } label: { Label("Compare with takeout", image: MimiIcon.takeout.rawValue) }
            Button { showMonth = true } label: { Label("My month’s receipt", image: "tab-list") }
            if !appState.taste.isEmpty {
                Section("For you learns from what you save, swap and skip, on this phone only") {
                    Button("Reset For you", systemImage: "arrow.counterclockwise") {
                        appState.taste = TasteProfile()
                        withAnimation(.snappy) {
                            frozen = feed()
                            position = nil
                            toast = Toast(message: "For you is back to the daily order")
                        }
                    }
                }
            }
            Button("About mimi", systemImage: "info.circle") { showAbout = true }
            Toggle(isOn: Binding(get: { appState.soundsOn }, set: { appState.soundsOn = $0 })) {
                Label("Sounds", systemImage: "speaker.wave.2")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.mimiOnDark)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("More options")
    }

    // MARK: A page

    private func page(_ pair: SwapPair, total: Int, number: Int) -> some View {
        FeedPage(
            pair: pair,
            isActive: position == pageId(pair) || (position == nil && number == 1),
            isSaved: appState.isSaved(pair.swap.id),
            isPlanned: appState.weekPlan.contains(pair.swap.id),
            takeoutCents: appState.takeoutCents,
            shareImage: shareImages[pageId(pair)],
            shareText: buildReceipt(original: pair.original, swap: pair.swap, dateLabel: dateLabel).shareText,
            onSave: { save(pair) },
            onDoubleTapSave: { if !appState.isSaved(pair.swap.id) { save(pair) } },
            onWeek: { addToWeek(pair) },
            onCompare: { compare = CompareRoute(originalId: pair.original.id) },
            onOpen: {
                appState.noteTaste(.opened, mealId: pair.swap.id)
                openMeal = MealRoute(mealId: pair.swap.id)
            },
            onSwap: { commit(pair) }
        )
        .accessibilityAction(named: "Next swap") { step(by: 1, total: total, from: number - 1) }
        .accessibilityAction(named: "Previous swap") { step(by: -1, total: total, from: number - 1) }
    }

    private func step(by delta: Int, total: Int, from index: Int) {
        let pairs = frozen ?? feed()
        guard let target = pairs[safe: index + delta] else { return }
        withAnimation(.snappy) { position = pageId(target) }
    }

    // MARK: Actions

    private func save(_ pair: SwapPair) {
        if !appState.isSaved(pair.swap.id) { SoundEffects.shared.play(.pop) }
        appState.toggleSaved(pair.swap.id)
    }

    private func addToWeek(_ pair: SwapPair) {
        guard !appState.weekPlan.contains(pair.swap.id) else {
            withAnimation(.snappy) { toast = Toast(message: "Already in this week’s plan") }
            return
        }
        guard !appState.weekPlan.isFull else {
            withAnimation(.snappy) { toast = Toast(message: "This week is full · 7 of 7") }
            return
        }
        if appState.addToWeek(pair.swap.id, replacing: pair.original.id) {
            SoundEffects.shared.play(.pop)
            withAnimation(.snappy) { toast = Toast(message: "Added to this week · \(appState.weekPlan.picks.count) of 7") }
        }
    }

    /// Swap it: stamp the saving on screen for a beat, then open the list.
    private func commit(_ pair: SwapPair) {
        guard stamp == nil else { return }
        dismissHint()
        let saved = compareMeals(pair.original, pair.swap).priceSavingsCents
        SoundEffects.shared.play(.stamp)
        withAnimation(.snappy) { stamp = SavedStamp(cents: saved) }
        appState.recordSwap(original: pair.original, swap: pair.swap)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 900 : 1200))
            // The stamp drops down toward where the list slides up from.
            withAnimation(.easeIn(duration: 0.3)) { stampLeaving = true }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 260))
            SoundEffects.shared.play(.print)
            appState.choose(pair.swap.id, comparedTo: pair.original.id)
            stamp = nil
            stampLeaving = false
        }
    }

    // MARK: First-run hint

    private var hintPill: some View {
        HStack(spacing: Space.sm) {
            Image(systemName: "hand.point.up.left")
                .font(.system(size: 15, weight: .semibold))
                .accessibilityHidden(true)
            Text("Swipe up for the next swap. Double-tap to save, hold for more.")
                .mimiText(.label)
        }
        .foregroundStyle(Color.mimiOnDark)
        .padding(.horizontal, Space.lg)
        .padding(.vertical, Space.sm)
        .background(Color.mimiSurfaceInverse.opacity(0.8), in: Capsule())
        .frame(maxWidth: .infinity)
        .onTapGesture { dismissHint() }
        .accessibilityAddTraits(.isStaticText)
    }

    private func runHint() async {
        guard appState.preferences != nil, !appState.swipeHintSeen else { return }
        try? await Task.sleep(for: .milliseconds(700))
        withAnimation(.snappy) { showHint = true }
        try? await Task.sleep(for: .seconds(5))
        dismissHint()
    }

    private func dismissHint() {
        guard showHint || !appState.swipeHintSeen else { return }
        withAnimation(.snappy) { showHint = false }
        appState.swipeHintSeen = true
    }

    @MainActor
    private func renderShareImage(_ pair: SwapPair) {
        let id = pageId(pair)
        guard shareImages[id] == nil else { return }
        let receipt = buildReceipt(original: pair.original, swap: pair.swap, dateLabel: dateLabel)
        let renderer = ImageRenderer(content: ReceiptPoster(pair: pair, receipt: receipt))
        renderer.scale = ReceiptPoster.renderScale
        if let image = renderer.uiImage { shareImages[id] = Image(uiImage: image) }
    }
}

/// One swap, full screen: the dish, the numbers that matter, and what you can do with it.
private struct FeedPage: View {
    let pair: SwapPair
    /// True while this page is the one on screen: its words rise in and its saving rolls up.
    let isActive: Bool
    let isSaved: Bool
    let isPlanned: Bool
    let takeoutCents: Int?
    let shareImage: Image?
    let shareText: String
    let onSave: () -> Void
    let onDoubleTapSave: () -> Void
    let onWeek: () -> Void
    let onCompare: () -> Void
    let onOpen: () -> Void
    let onSwap: () -> Void

    @State private var burst = 0
    /// A slow push-in on the photo while you look at it, so the feed feels alive.
    @State private var drift = false
    /// The saving as shown: rolls up from zero each time the page arrives.
    @State private var shownPct = 0
    @State private var showSources = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let c = compareMeals(pair.original, pair.swap)
        let still = reduceMotion

        ZStack(alignment: .bottom) {
            MealPhotoView(meal: pair.swap, monogramSize: 96)
                .scaleEffect(still ? 1 : (drift ? 1.2 : 1.1))
                // The photo moves a little slower than the page as you swipe: depth.
                .scrollTransition(.interactive, axis: .vertical) { content, phase in
                    content.offset(y: still ? 0 : phase.value * 90)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .onAppear {
                    guard !still else { return }
                    withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) { drift = true }
                }
                .onDisappear { drift = false }
                .overlay {
                    // Only as much shade as the words need; the food gets the rest.
                    LinearGradient(
                        stops: [
                            .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.38),
                            .init(color: Color.mimiSurfaceInverse.opacity(0.7), location: 0.56),
                            .init(color: Color.mimiSurfaceInverse.opacity(0.92), location: 0.72),
                            .init(color: Color.mimiSurfaceInverse.opacity(0.97), location: 1),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    onDoubleTapSave()
                    burst += 1
                }
                .onTapGesture { onOpen() }
                .contextMenu { menu }
                .accessibilityHidden(true)

            HeartBurst(trigger: burst)

            VStack(alignment: .leading, spacing: 0) {
                info(c)
                    // Over a full-screen photo there is a fixed height to fill; beyond AX2 the text
                    // climbs into the filters at the top.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                Button(action: onSwap) {
                    Text("Swap it and make my list")
                }
                .buttonStyle(TonightButtonStyle(kind: .primary))
                .padding(.top, Space.lg)
                .rise(isActive, order: 4)
            }
            .padding(.horizontal, Space.xl)
            .padding(.bottom, Space.lg)
            .background(alignment: .bottom) {
                // Shade that grows with the words, so large text never lands on bright food.
                LinearGradient(
                    stops: [
                        .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.75), location: 0.3),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.92), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.top, -90)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .onChange(of: isActive, initial: true) { _, active in
            guard active else { return }
            let target = max(c.priceSavingsPct, 0)
            if still {
                shownPct = target
            } else {
                shownPct = 0
                withAnimation(.snappy(duration: 0.9).delay(0.15)) { shownPct = target }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func info(_ c: MealComparison) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            // The one number that matters, big. A percentage holds up when a store's prices run
            // higher or lower than the estimate; the rounded dollars follow in the line below.
            if c.priceSavingsCents > 0 {
                let heroLayout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
                heroLayout {
                    Text("\(shownPct)%")
                        .font(.custom(MimiFont.chunky, size: 54, relativeTo: .largeTitle))
                        .foregroundStyle(Color.mimiHighlight)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText(value: Double(shownPct)))
                        .shadow(color: .black.opacity(0.45), radius: 12, y: 2)
                    Text("less tonight")
                        .font(.custom("BricolageGrotesque-Medium", size: 17, relativeTo: .headline))
                        .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(c.priceSavingsPct)% less tonight, about \(Format.approxMoney(c.priceSavingsCents)) a serving")
                .rise(isActive, order: 0)
            }

            HStack(alignment: .firstTextBaseline, spacing: Space.md) {
                Button(action: onOpen) {
                    Text(pair.swap.name)
                        .font(.custom(MimiFont.chunky, size: 32, relativeTo: .title))
                        .foregroundStyle(Color.mimiOnDark)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHint("Opens the meal page")
                Spacer(minLength: 0)
                // Add to week and Save sit in plain sight; the long-press menu keeps the rest.
                Button(action: onWeek) {
                    MiIcon(isPlanned ? .weekAdded : .weekAdd, size: 26)
                        .foregroundStyle(isPlanned ? Color.mimiHighlight : Color.mimiOnDark)
                        .shadow(color: .black.opacity(0.35), radius: 6, y: 2)
                        .pop(trigger: isPlanned)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MimiPressStyle())
                .disabled(isPlanned)
                .sensoryFeedback(.selection, trigger: isPlanned)
                .accessibilityLabel(isPlanned ? "\(pair.swap.name) is in this week’s plan" : "Add \(pair.swap.name) to this week")
                Button(action: onSave) {
                    MiIcon(isSaved ? .heartFill : .heart, size: 26)
                        .foregroundStyle(isSaved ? Color.mimiAction : Color.mimiOnDark)
                        .shadow(color: .black.opacity(0.35), radius: 6, y: 2)
                        .pop(trigger: isSaved)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MimiPressStyle())
                .sensoryFeedback(.selection, trigger: isSaved)
                .accessibilityLabel(isSaved ? "Remove \(pair.swap.name) from saved" : "Save \(pair.swap.name)")
            }
            .rise(isActive, order: 1)

            // Everything else in one quiet line. Tap it for the side-by-side comparison.
            Button(action: onCompare) {
                (Text(detailLine(c)) + Text("  ") + Text(Image(systemName: "chevron.right")).font(.system(size: 12, weight: .bold)))
                    .font(.custom("BricolageGrotesque-Regular", size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.78))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the full comparison")
            .rise(isActive, order: 2)

            Button {
                withAnimation(.snappy) { showSources.toggle() }
            } label: {
                Text(showSources
                     ? "\(priceSourceLabel(meals: [pair.original, pair.swap])). Check labels for allergens."
                     : "\(compactPriceSourceLabel([pair.original, pair.swap])). Check labels for allergens.")
                    .font(.custom("IBMPlexMono-Medium", size: 10, relativeTo: .caption2))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.72))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
            .buttonStyle(.plain)
            .accessibilityHint(showSources ? "Shows the short version" : "Shows every price source")
            .rise(isActive, order: 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "About $1.25 a serving, instead of sesame tofu bowl. Keeps 75% of the protein, ready in 15 min."
    /// Rounded: these are estimates, and the cents would claim a precision they don't have. The original's
    /// price isn't repeated here: the percentage above already compares them, and a rounded "$2.75"
    /// struck through next to the exact "$2.74" on Compare and the List read as two different prices.
    private func detailLine(_ c: MealComparison) -> AttributedString {
        var line = AttributedString("About \(Format.approxMoney(pair.swap.priceCentsPerServing)) a serving, instead of \(pair.original.name.lowercased())")
        let gain = proteinGainG(pair.original, pair.swap)
        let protein = gain > 0 ? "\(Format.number(gain)) g more protein" : "keeps \(c.proteinRetainedPct)% of the protein"
        var tail = ". \(protein.prefix(1).uppercased() + protein.dropFirst()), ready in \(pair.swap.timeMinutes) min"
        if let takeoutCents, takeoutCents > pair.swap.priceCentsPerServing {
            tail += ", about \(Format.approxMoney(takeoutCents - pair.swap.priceCentsPerServing)) less than your usual takeout"
        }
        line += AttributedString(tail + ".")
        return line
    }

    /// Long-press the dish: everything the old button rail did.
    @ViewBuilder private var menu: some View {
        Button(action: onSave) {
            Label(isSaved ? "Remove from saved" : "Save", image: isSaved ? MimiIcon.heartFill.rawValue : MimiIcon.heart.rawValue)
        }
        Button(action: onWeek) {
            Label(isPlanned ? "In this week’s plan" : "Add to this week",
                  image: isPlanned ? MimiIcon.weekAdded.rawValue : MimiIcon.weekAdd.rawValue)
        }
        .disabled(isPlanned)
        Button(action: onCompare) { Label("Compare with the original", systemImage: "list.bullet.rectangle") }
        if let shareImage {
            ShareLink(item: shareImage, subject: Text("Tonight’s swap"), message: Text(shareText),
                      preview: SharePreview("Tonight’s swap", image: shareImage)) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        } else {
            ShareLink(item: shareText, subject: Text("Tonight’s swap")) { Label("Share", systemImage: "square.and.arrow.up") }
        }
    }
}

private extension View {
    /// Words rise into place, one after another, when their page arrives.
    func rise(_ active: Bool, order: Int) -> some View {
        modifier(Rise(active: active, order: order))
    }
}

private struct Rise: ViewModifier {
    let active: Bool
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(active || reduceMotion ? 1 : 0)
            .offset(y: active || reduceMotion ? 0 : 18)
            .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.82).delay(active ? Double(order) * 0.06 : 0), value: active)
    }
}

/// Where you are in the feed: a slim track on the right edge with a segment that slides.
private struct FeedProgress: View {
    let index: Int
    let total: Int

    @State private var showCount = false

    var body: some View {
        let height: CGFloat = 120
        let segment = max(height / CGFloat(max(total, 1)), 10)
        HStack(spacing: 8) {
        Text("\(min(index + 1, total)) of \(total)")
            .font(.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2))
            .foregroundStyle(Color.mimiOnDark)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.mimiSurfaceInverse.opacity(0.7), in: Capsule())
            .opacity(showCount ? 1 : 0)
            .offset(x: showCount ? 0 : 8)
            .accessibilityHidden(true)
        Capsule()
            .fill(Color.mimiOnDark.opacity(0.18))
            .frame(width: 3, height: height)
            .overlay(alignment: .top) {
                Capsule()
                    .fill(Color.mimiOnDark.opacity(0.9))
                    .frame(width: 3, height: segment)
                    .offset(y: (height - segment) * CGFloat(index) / CGFloat(max(total - 1, 1)))
                    .animation(.snappy, value: index)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Swap \(min(index + 1, total)) of \(total)")
        }
        .task(id: index) {
            withAnimation(.snappy) { showCount = true }
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.easeOut(duration: 0.4)) { showCount = false }
        }
    }
}

/// The last page of the feed: a calm ending instead of a dead stop.
private struct FeedEndCard: View {
    let summary: LedgerSummary
    let onBrowse: () -> Void
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: Space.lg) {
            Spacer()
            TomatoMark(size: 88)
            Text("That’s all for tonight")
                .font(.custom(MimiFont.chunky, size: 32, relativeTo: .largeTitle))
                .foregroundStyle(Color.mimiOnDark)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if summary.swapCount > 0 {
                Text("\(Format.money(summary.totalSavedCents)) saved so far ·\(summary.swapCount) swap\(summary.swapCount == 1 ? "" : "s")")
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiHighlight)
                    .multilineTextAlignment(.center)
                Text("Estimated from the prices Mimi shows.")
                    .font(.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.72))
            } else {
                Text("New picks tomorrow. You can browse every meal now.")
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
            Spacer()
            Button("Browse all meals", action: onBrowse)
                .buttonStyle(TonightButtonStyle(kind: .primary))
            Button("Back to tonight’s first pick", action: onRestart)
                .buttonStyle(TonightButtonStyle(kind: .outline))
        }
        .padding(.horizontal, Space.xl)
        .padding(.bottom, Space.lg)
        .padding(.top, 120)
        .background(Color.mimiSurfaceInverse)
    }
}

struct SavedStamp: Equatable {
    let cents: Int
    let id = UUID()
}

/// The payoff after Swap it: the saving lands like a rubber stamp, then the list opens.
private struct SavedStampView: View {
    let stamp: SavedStamp
    var leaving = false
    @State private var landed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.mimiSurfaceInverse.opacity(leaving ? 0 : 0.86).ignoresSafeArea()
            VStack(spacing: Space.sm) {
                Text("+\(Format.approxMoney(stamp.cents))")
                    .font(.custom(MimiFont.chunky, size: 72, relativeTo: .largeTitle))
                    .foregroundStyle(Color.mimiHighlight)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("SAVED TONIGHT")
                    .font(.custom("IBMPlexMono-SemiBold", size: 16, relativeTo: .headline))
                    .tracking(3)
                    .foregroundStyle(Color.mimiOnDark)
                Text("Estimated. Opening your list…")
                    .font(.custom("IBMPlexMono-Medium", size: 12, relativeTo: .caption))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.65))
                    .padding(.top, Space.xs)
            }
            .padding(.horizontal, Space.xxl)
            .padding(.vertical, Space.xl)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.mimiHighlight, style: StrokeStyle(lineWidth: 4, dash: [14, 5]))
            )
            .rotationEffect(.degrees(reduceMotion ? 0 : -6))
            .scaleEffect(leaving ? 0.22 : (landed || reduceMotion ? 1 : 1.7))
            .offset(y: leaving && !reduceMotion ? 420 : 0)
            .opacity(leaving ? 0 : (landed || reduceMotion ? 1 : 0))
        }
        .onAppear {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.55)) { landed = true }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: landed) { _, now in now }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Saved about \(Format.approxMoney(stamp.cents)) tonight. Writing your list.")
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// The big heart that blooms where you double-tap to save, then floats away.
private struct HeartBurst: View {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        MiIcon(.heartFill, size: 110)
            .foregroundStyle(Color.mimiAction)
            .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
            .keyframeAnimator(initialValue: BurstState(), trigger: trigger) { view, state in
                view.scaleEffect(state.scale).opacity(state.opacity).offset(y: state.lift)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    SpringKeyframe(1.15, duration: 0.18, spring: .bouncy)
                    SpringKeyframe(1.0, duration: 0.2)
                    LinearKeyframe(1.0, duration: 0.35)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(1, duration: 0.05)
                    LinearKeyframe(1, duration: 0.5)
                    LinearKeyframe(0, duration: 0.25)
                }
                KeyframeTrack(\.lift) {
                    LinearKeyframe(0, duration: 0.5)
                    LinearKeyframe(reduceMotion ? 0 : -60, duration: 0.3)
                }
            }
            .frame(maxHeight: .infinity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    struct BurstState {
        var scale: CGFloat = 0.2
        var opacity: Double = 0
        var lift: CGFloat = 0
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

/// Buttons on the dark Tonight screen: apricot primary, outlined, and a subtle filled one.
struct TonightButtonStyle: ButtonStyle {
    enum Kind { case primary, outline, subtle }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .mimiText(.label)
            .foregroundStyle(kind == .primary ? Color.mimiSurfaceInverse : Color.mimiOnDark)
            .frame(maxWidth: .infinity, minHeight: kind == .primary ? 52 : 48)
            .padding(.horizontal, Space.lg)
            .modifier(Face(kind: kind, background: background, isPressed: configuration.isPressed))
    }

    /// The yolk primary is tactile; outline and subtle buttons just squish.
    private struct Face: ViewModifier {
        let kind: Kind
        let background: Color
        let isPressed: Bool

        func body(content: Content) -> some View {
            if kind == .primary {
                content.tactile(fill: background, isPressed: isPressed)
            } else {
                content
                    .background(background, in: Capsule())
                    .overlay(Capsule().strokeBorder(kind == .outline ? Color.mimiOnDark.opacity(0.3) : Color.clear))
                    .pressable(isPressed)
                    .contentShape(Capsule())
            }
        }
    }

    private var background: Color {
        switch kind {
        case .primary: return .mimiHighlight
        case .outline: return .clear
        case .subtle: return Color.mimiOnDark.opacity(0.1)
        }
    }
}

