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
                if total > 0 {
                    Text("\(number) / \(total)")
                        .font(.custom("IBMPlexMono-Medium", size: 12, relativeTo: .caption))
                        .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .accessibilityLabel("Swap \(number) of \(total)")
                }
                moreMenu(pair)
            }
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
                Spacer(minLength: 0)
                let summary = appState.ledger.summary(today: .now)
                if summary.swapCount > 0 {
                    Button { showMonth = true } label: {
                        Text("\(Format.money(summary.totalSavedCents)) saved")
                            .font(.custom("BricolageGrotesque-SemiBold", size: 12, relativeTo: .caption))
                            .foregroundStyle(Color.mimiSurfaceInverse)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.mimiHighlight, in: Capsule())
                    }
                    .buttonStyle(MimiPressStyle())
                    .accessibilityHint("Opens this month's savings receipt. Estimated.")
                }
            }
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
            Text("Swipe up for the next swap. Double-tap to save.")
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
                    LinearGradient(
                        stops: [
                            .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.35),
                            .init(color: Color.mimiSurfaceInverse.opacity(0.82), location: 0.68),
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
                .accessibilityHidden(true)

            HeartBurst(trigger: burst)

            VStack(alignment: .leading, spacing: Space.md) {
                HStack(alignment: .bottom, spacing: Space.md) {
                    info(c)
                    rail
                }
                Button(action: onSwap) {
                    Label { Text("Swap it and make my list") } icon: { MiIcon(.cookFill, size: 19) }
                }
                .buttonStyle(TonightButtonStyle(kind: .primary))
            }
            .padding(.horizontal, Space.xl)
            .padding(.bottom, Space.lg)
        }
        .accessibilityElement(children: .contain)
    }

    private func info(_ c: MealComparison) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("CRAVING \(pair.original.craving.phrase.uppercased())?")
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiHighlight)
            Button(action: onOpen) {
                Text(pair.swap.name)
                    .font(.custom(MimiFont.chunky, size: 36, relativeTo: .largeTitle))
                    .foregroundStyle(Color.mimiOnDark)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .minimumScaleFactor(0.75)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint("Opens the meal page")

            FlowChips(chips: chips(c))

            // Tap "instead of …" for the full side-by-side comparison.
            Button(action: onCompare) {
            HStack(spacing: Space.sm) {
                MealPhotoView(meal: pair.original, monogramSize: 14)
                    .frame(width: 30, height: 30)
                    .clipShape(Circle())
                    .saturation(0.4)
                    .overlay(Circle().strokeBorder(Color.mimiOnDark.opacity(0.6), lineWidth: 1.5))
                    .accessibilityHidden(true)
                (Text("instead of ") + Text(pair.original.name).bold() + Text(" · ")
                    + Text(Format.money(pair.original.priceCentsPerServing)).strikethrough())
                    .font(.custom("BricolageGrotesque-Regular", size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.9))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.6))
            }
            .padding(.vertical, 4)
            .padding(.trailing, Space.sm)
            .contentShape(Rectangle())
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityHint("Opens the full comparison")

            Text("\(priceSourceLabel(meals: [pair.original, pair.swap])) · Check labels for allergens.")
                .font(.custom("IBMPlexMono-Medium", size: 10, relativeTo: .caption2))
                .foregroundStyle(Color.mimiOnDark.opacity(0.55))
                .lineSpacing(1)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chips(_ c: MealComparison) -> [FlowChips.Chip] {
        var chips: [FlowChips.Chip] = []
        if c.priceSavingsCents > 0 {
            chips.append(.init(text: "Save \(Format.money(c.priceSavingsCents))", tone: .savings))
        }
        let gain = proteinGainG(pair.original, pair.swap)
        chips.append(.init(text: gain > 0 ? "+\(Format.number(gain))g protein" : "\(c.proteinRetainedPct)% protein", tone: .plain))
        chips.append(.init(text: "\(pair.swap.timeMinutes) min", tone: .plain))
        if let takeoutCents, takeoutCents > pair.swap.priceCentsPerServing {
            chips.append(.init(text: "\(Format.money(takeoutCents - pair.swap.priceCentsPerServing)) less than takeout", tone: .plain))
        }
        return chips
    }

    private var rail: some View {
        VStack(spacing: Space.md) {
            RailButton(title: isSaved ? "Saved" : "Save", isOn: isSaved, action: onSave) {
                MiIcon(isSaved ? .heartFill : .heart, size: 24)
                    .foregroundStyle(isSaved ? Color.mimiAction : Color.mimiOnDark)
                    .pop(trigger: isSaved)
            }
            .accessibilityLabel(isSaved ? "Remove \(pair.swap.name) from saved" : "Save \(pair.swap.name)")

            RailButton(title: isPlanned ? "Planned" : "Week", isOn: isPlanned, action: onWeek) {
                MiIcon(isPlanned ? .weekAdded : .weekAdd, size: 24)
                    .foregroundStyle(isPlanned ? Color.mimiHighlight : Color.mimiOnDark)
            }
            .accessibilityLabel(isPlanned ? "In this week's plan" : "Add to this week")

            Group {
                if let shareImage {
                    ShareLink(item: shareImage, subject: Text("Tonight’s swap"), message: Text(shareText),
                              preview: SharePreview("Tonight’s swap", image: shareImage)) { shareLabel }
                } else {
                    ShareLink(item: shareText, subject: Text("Tonight’s swap")) { shareLabel }
                }
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityLabel("Share this swap")
        }
    }

    private var shareLabel: some View {
        VStack(spacing: 4) {
            railCircle {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Color.mimiOnDark)
            }
            Text("Share")
                .font(.custom("BricolageGrotesque-SemiBold", size: 11, relativeTo: .caption2))
                .foregroundStyle(Color.mimiOnDark)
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
                    .foregroundStyle(Color.mimiOnDark.opacity(0.55))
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
                Text("+\(Format.money(stamp.cents))")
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
        .accessibilityLabel("Saved an estimated \(Format.money(stamp.cents)) tonight. Writing your list.")
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// The round, frosted buttons down the right side of a feed page.
private struct RailButton<Icon: View>: View {
    let title: String
    let isOn: Bool
    let action: () -> Void
    @ViewBuilder var icon: Icon

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                railCircle { icon }
                Text(title)
                    .font(.custom("BricolageGrotesque-SemiBold", size: 11, relativeTo: .caption2))
                    .foregroundStyle(Color.mimiOnDark)
            }
        }
        .buttonStyle(MimiPressStyle())
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

private func railCircle<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
    content()
        .frame(width: 50, height: 50)
        .background(.ultraThinMaterial.opacity(0.9), in: Circle())
        .environment(\.colorScheme, .dark)
}

/// Chips that wrap onto a second line when they don't fit.
private struct FlowChips: View {
    struct Chip: Hashable {
        enum Tone { case savings, plain }
        let text: String
        let tone: Tone
    }
    let chips: [Chip]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { ForEach(chips, id: \.self, content: chip) }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) { ForEach(chips.prefix(2), id: \.self, content: chip) }
                HStack(spacing: 8) { ForEach(chips.dropFirst(2), id: \.self, content: chip) }
            }
        }
    }

    private func chip(_ chip: Chip) -> some View {
        Text(chip.text)
            .font(.custom("BricolageGrotesque-SemiBold", size: 13, relativeTo: .footnote))
            .foregroundStyle(Color.mimiOnDark)
            .lineLimit(1)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(chip.tone == .savings ? Color.mimiAccentFill : Color.mimiOnDark.opacity(0.16), in: Capsule())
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

