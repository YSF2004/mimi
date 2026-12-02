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
    @State private var showPantry = false
    @State private var showTakeout = false
    @State private var showHint = false

    private var dateLabel: String {
        Date.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day(.twoDigits)).uppercased()
    }

    /// All swaps, starting from today's pick, narrowed by the filter.
    private func feed() -> [SwapPair] {
        let pairs = swapPairs(appState.meals, preferences: appState.effectivePreferences, pantry: appState.pantry)
        guard !pairs.isEmpty else { return [] }
        let start = tonightsIndex(count: pairs.count, on: .now)
        let ordered = Array(pairs[start...] + pairs[..<start])
        switch filter {
        case .forYou: return ordered
        case .quick: return ordered.filter { $0.swap.tags.contains(.quick) || $0.swap.timeMinutes <= 20 }
        case .protein: return ordered.filter { $0.swap.tags.contains(.highProtein) }
        }
    }

    var body: some View {
        let pairs = feed()
        let current = pairs.firstIndex { pageId($0) == position } ?? 0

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
                                .containerRelativeFrame([.horizontal, .vertical])
                                .id(pageId(pair))
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $position)
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
            }

            topBar(number: current + 1, total: pairs.count)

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
        .sheet(isPresented: $showPantry) { NavigationStack { PantryView() } }
        .sheet(isPresented: $showTakeout) {
            NavigationStack { TakeoutView() }
                .presentationDetents([.medium])
        }
        .onChange(of: filter) { position = nil }
        .onChange(of: position) { if position != nil { dismissHint() } }
        // Re-runs when setup finishes, so the hint isn't shown behind the setup screen.
        .task(id: appState.preferences != nil) { await runHint() }
        .task(id: "\(position ?? "")-\(appState.pricesVersion)") {
            if let pair = pairs[safe: current] { renderShareImage(pair) }
        }
        .sensoryFeedback(.selection, trigger: position)
        .sensoryFeedback(.success, trigger: appState.ledger.entries.count)
        .toast($toast)
    }

    private func pageId(_ pair: SwapPair) -> String { "\(pair.original.id)>\(pair.swap.id)" }

    // MARK: Top bar

    private func topBar(number: Int, total: Int) -> some View {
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
                moreMenu
            }
            HStack(spacing: Space.lg) {
                ForEach(Filter.allCases) { option in
                    Button {
                        withAnimation(.snappy) { filter = option }
                    } label: {
                        Text(option.rawValue)
                            .font(.custom(filter == option ? "Inter-SemiBold" : "Inter-Medium", size: 15, relativeTo: .subheadline))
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
                            .font(.custom("Inter-SemiBold", size: 12, relativeTo: .caption))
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

    private var moreMenu: some View {
        Menu {
            Button { appState.showPreferences = true } label: { Label("Goal and foods to skip", systemImage: "slider.horizontal.3") }
            Button { showTakeout = true } label: { Label("Compare with takeout", image: MimiIcon.takeout.rawValue) }
            Button { showMonth = true } label: { Label("My month’s receipt", image: "tab-list") }
            Button { showPantry = true } label: { Label("My pantry", image: MimiIcon.pantry.rawValue) }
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
            onOpen: { openMeal = MealRoute(mealId: pair.swap.id) },
            onSwap: { commit(pair) },
            onKeepOriginal: { appState.choose(pair.original.id, comparedTo: pair.original.id) }
        )
        .accessibilityAction(named: "Next swap") { step(by: 1, total: total, from: number - 1) }
        .accessibilityAction(named: "Previous swap") { step(by: -1, total: total, from: number - 1) }
    }

    private func step(by delta: Int, total: Int, from index: Int) {
        let pairs = feed()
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

    private func commit(_ pair: SwapPair) {
        dismissHint()
        SoundEffects.shared.play(.print)
        appState.recordSwap(original: pair.original, swap: pair.swap)
        appState.choose(pair.swap.id, comparedTo: pair.original.id)
    }

    // MARK: First-run hint

    private var hintPill: some View {
        HStack(spacing: Space.sm) {
            Image(systemName: "hand.point.up.left")
                .font(.system(size: 15, weight: .semibold))
                .accessibilityHidden(true)
            Text("Swipe up for another swap · double-tap to save")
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
    let onKeepOriginal: () -> Void

    @State private var burst = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let c = compareMeals(pair.original, pair.swap)

        ZStack(alignment: .bottom) {
            MealPhotoView(meal: pair.swap, monogramSize: 96)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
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
                    Label { Text("Swap it · build my list") } icon: { MiIcon(.cookFill, size: 19) }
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

            HStack(spacing: Space.sm) {
                MealPhotoView(meal: pair.original, monogramSize: 14)
                    .frame(width: 30, height: 30)
                    .clipShape(Circle())
                    .saturation(0.4)
                    .overlay(Circle().strokeBorder(Color.mimiOnDark.opacity(0.6), lineWidth: 1.5))
                    .accessibilityHidden(true)
                (Text("instead of ") + Text(pair.original.name).bold() + Text(" · ")
                    + Text(Format.money(pair.original.priceCentsPerServing)).strikethrough())
                    .font(.custom("Inter-Regular", size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.9))
                    .lineLimit(2)
            }

            Text("\(priceSourceLabel(meals: [pair.original, pair.swap])) · Check labels for allergens.")
                .font(.custom("IBMPlexMono-Medium", size: 10, relativeTo: .caption2))
                .foregroundStyle(Color.mimiOnDark.opacity(0.6))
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

            RailButton(title: "Compare", isOn: false, action: onCompare) {
                Image("tab-list").renderingMode(.template).resizable().scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(Color.mimiOnDark)
            }
            .accessibilityLabel("See the full comparison")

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

            Menu {
                Button("Keep the original instead", systemImage: "arrow.uturn.backward", action: onKeepOriginal)
            } label: {
                railCircle { Image(systemName: "ellipsis").font(.system(size: 18, weight: .bold)).foregroundStyle(Color.mimiOnDark) }
            }
            .accessibilityLabel("More for this swap")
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
                .font(.custom("Inter-SemiBold", size: 11, relativeTo: .caption2))
                .foregroundStyle(Color.mimiOnDark)
        }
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
                    .font(.custom("Inter-SemiBold", size: 11, relativeTo: .caption2))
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
            .font(.custom("Inter-SemiBold", size: 13, relativeTo: .footnote))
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

