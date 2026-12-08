import SwiftUI
import MimiCore

/// Choice: a full-screen feed of dinners, one dish per page with what it costs a serving, starting on
/// today's pick (the one the widget and the 5pm reminder name). Swipe up for another, tap for the dish.
struct TonightView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var position: String?
    @State private var toast: Toast?
    @State private var openMeal: MealRoute?
    @State private var showSettings = false
    @State private var showHint = false
    /// The feed's order for this visit. Re-sorted when preferences or the day change,
    /// never mid-scroll, so a page doesn't jump while you're looking at it.
    @State private var frozen: [SwapPair]?
    /// When the current page came on screen: a quick swipe past is a "not tonight".
    @State private var enteredAt = Date.now
    /// Height of the tab bar and home indicator. Pages fill the whole screen, so their buttons
    /// are lifted by this much to sit above the tab bar.
    @State private var bottomInset: CGFloat = 0

    /// Today's pick first, then the rest in the order that suits this person best.
    private func feed() -> [SwapPair] {
        let pairs = swapPairs(appState.meals, preferences: appState.effectivePreferences, pantry: appState.pantry)
        let rotation = appState.dailyPairs
        guard !pairs.isEmpty, !rotation.isEmpty else { return [] }
        let start = tonightsIndex(count: rotation.count, on: .now, from: appState.firstDay)
        // Today's pick first, then the rest of the rotation, then every other dish Mimi picks. Each
        // dish once.
        let inRotation = Set(rotation)
        let ordered = uniqueSwaps(Array(rotation[start...] + rotation[..<start]) + pairs.filter { !inRotation.contains($0) })
        guard let first = ordered.first else { return [] }
        let rest = personalized(Array(ordered.dropFirst()), by: appState.taste)
        return [first] + rest
    }

    var body: some View {
        feedScreen
            .sheet(isPresented: $showSettings) { NavigationStack { SettingsView() } }
            #if DEBUG
            // Screenshot hook (debug builds only): -mimiSheet settings opens Settings.
            .onAppear {
                if UserDefaults.standard.string(forKey: "mimiSheet") == "settings" { showSettings = true }
            }
            #endif
    }

    private var feedScreen: some View {
        let pairs = frozen ?? feed()
        let atEnd = position == Self.endId
        let current = atEnd ? max(pairs.count - 1, 0) : (pairs.firstIndex { pageId($0) == position } ?? 0)

        return ZStack(alignment: .top) {
            if pairs.isEmpty {
                EmptyStateView(
                    title: "Nothing to pick today",
                    message: "Your skip list rules out every meal Mimi picks. Skip fewer foods to open more.",
                    actionTitle: "Edit foods to skip",
                    action: { appState.showPreferences = true },
                    art: "empty-plate"
                )
                .padding(.top, 120)
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(pairs.enumerated()), id: \.element.swap.id) { offset, pair in
                            page(pair, total: pairs.count, number: offset + 1)
                                .padding(.bottom, bottomInset)
                                .containerRelativeFrame([.horizontal, .vertical])
                                .id(pageId(pair))
                        }
                        FeedEndCard(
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

            topBar

            if !pairs.isEmpty {
                FeedProgress(index: atEnd ? pairs.count - 1 : current, total: pairs.count)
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
        .onAppear { DispatchQueue.main.async { MimiAppearance.setTabBar(dark: true) } }
        .onDisappear { MimiAppearance.setTabBar(dark: false) }
        .navigationDestination(item: $openMeal) { MealDetailView(mealId: $0.mealId) }
        .onChange(of: position) { old, new in
            if new != nil { dismissHint() }
            learnFromDwell(leaving: old, pairs: pairs)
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

    private func pageId(_ pair: SwapPair) -> String { pair.swap.id }

    // MARK: Top bar

    private var topBar: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(spacing: Space.md) {
                // Anchored to the day, like a menu: "Thursday dinner".
                Text("\(Date.now.formatted(.dateTime.weekday(.wide)))’s pick")
                    .font(.custom(MimiFont.chunky, size: 24, relativeTo: .title2))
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
        Button { showSettings = true } label: {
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

    private func page(_ pair: SwapPair, total: Int, number: Int) -> some View {
        FeedPage(
            pair: pair,
            isActive: position == pageId(pair) || (position == nil && number == 1),
            isOnList: appState.chosenMealId == pair.swap.id,
            onOpen: {
                appState.noteTaste(.opened, mealId: pair.swap.id)
                openMeal = MealRoute(mealId: pair.swap.id)
            },
            onChoose: { commit(pair) },
            onOpenList: { appState.showList = true }
        )
        .accessibilityAction(named: "Next meal") { step(by: 1, total: total, from: number - 1) }
        .accessibilityAction(named: "Previous meal") { step(by: -1, total: total, from: number - 1) }
    }

    private func step(by delta: Int, total: Int, from index: Int) {
        let pairs = frozen ?? feed()
        guard let target = pairs[safe: index + delta] else { return }
        withAnimation(.snappy) { position = pageId(target) }
    }

    // MARK: Actions

    /// Make my list: the list slides up over the feed, so you never lose your place.
    private func commit(_ pair: SwapPair) {
        dismissHint()
        SoundEffects.shared.play(.print)
        appState.choose(pair.swap.id)
    }

    // MARK: First-run hint

    private var hintPill: some View {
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
}

/// One dinner, full screen: the dish, what it costs a serving, and the one thing to do with it.
private struct FeedPage: View {
    let pair: SwapPair
    /// True while this page is the one on screen: its words rise in.
    let isActive: Bool
    /// Already on the list: the button opens the list instead of making it again.
    let isOnList: Bool
    let onOpen: () -> Void
    let onChoose: () -> Void
    let onOpenList: () -> Void

    /// A slow push-in on the photo while you look at it, so the feed feels alive.
    @State private var drift = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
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
                .onTapGesture { onOpen() }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                info
                    // Over a full-screen photo there is a fixed height to fill; beyond AX2 the text
                    // climbs into the filters at the top.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                Button(action: isOnList ? onOpenList : onChoose) {
                    Text(isOnList ? "On your list · Open it" : "Make my list")
                }
                .buttonStyle(TonightButtonStyle(kind: .primary, icon: .asset("tab-list-fill")))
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
        .accessibilityElement(children: .contain)
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            // One number on the page: what the dish costs a serving.
            Button(action: onOpen) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Format.money(pair.swap.priceCentsPerServing))
                        .font(.custom(MimiFont.chunky, size: 54, relativeTo: .largeTitle))
                        // Already poster-sized; growing it further pushes the page up under the
                        // title at the largest text sizes. The words beside it still scale.
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .foregroundStyle(Color.mimiHighlight)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .shadow(color: .black.opacity(0.45), radius: 12, y: 2)
                    Text("a serving")
                        .font(.custom("BricolageGrotesque-Medium", size: 17, relativeTo: .headline))
                        .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(Format.money(pair.swap.priceCentsPerServing)) a serving")
            .accessibilityHint("Opens the dish")
            .rise(isActive, order: 0)

            Button(action: onOpen) {
                Text(pair.swap.name)
                    .font(.custom(MimiFont.chunky, size: 32, relativeTo: .title))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .foregroundStyle(Color.mimiOnDark)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint("Opens the dish")
            .rise(isActive, order: 1)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(Format.number(pair.swap.proteinG))g protein · \(pair.swap.timeMinutes) min")
                    .font(.custom("BricolageGrotesque-Medium", size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.85))
                // Where the price comes from, worded the same on every screen.
                Text(priceSourceLine(meals: [pair.swap]))
                    .font(.custom("BricolageGrotesque-Medium", size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .rise(isActive, order: 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
            .font(.custom("BricolageGrotesque-Medium", size: 12, relativeTo: .caption2))
            .foregroundStyle(Color.mimiOnDark)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.mimiSurfaceInverse.opacity(0.85), in: Capsule())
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
        }
        // One element for the count and the track, so VoiceOver's frame isn't a 3pt sliver.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Meal \(min(index + 1, total)) of \(total)")
        .task(id: index) {
            withAnimation(.snappy) { showCount = true }
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.easeOut(duration: 0.4)) { showCount = false }
        }
    }
}

/// The last page of the feed: back to the top, or on to Browse.
private struct FeedEndCard: View {
    let onBrowse: () -> Void
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: Space.lg) {
            Spacer()
            TomatoMark(size: 88)
            Text("That’s every pick")
                .font(.custom(MimiFont.chunky, size: 32, relativeTo: .largeTitle))
                .foregroundStyle(Color.mimiOnDark)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text(PickPromise.sentence + " Browse has every meal Mimi knows.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                .multilineTextAlignment(.center)
            Spacer()
            Button("Back to today’s pick", action: onRestart)
                .buttonStyle(TonightButtonStyle(kind: .primary))
            Button("Browse every meal", action: onBrowse)
                .buttonStyle(TonightButtonStyle(kind: .outline))
        }
        .padding(.horizontal, Space.xl)
        .padding(.bottom, Space.lg)
        .padding(.top, 120)
        .background(Color.mimiSurfaceInverse)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

/// Buttons on the dark Tonight screens: a yolk ticket for the one thing to tap, and a "clip along
/// the dotted line" coupon outline for the way back.
struct TonightButtonStyle: ButtonStyle {
    enum Kind { case primary, outline, subtle }
    let kind: Kind
    var icon: TicketIcon? = .arrow

    func makeBody(configuration: Configuration) -> some View {
        if kind == .primary {
            TicketButtonStyle(fill: .mimiHighlight, ink: .mimiSurfaceInverse, icon: icon)
                .makeBody(configuration: configuration)
        } else {
            configuration.label
                .font(.custom(MimiFont.chunky, size: 17, relativeTo: .headline))
                .foregroundStyle(Color.mimiOnDark)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding(.horizontal, Space.lg)
                .background(kind == .subtle ? Color.mimiOnDark.opacity(0.1) : .clear, in: TicketShape())
                .overlay {
                    if kind == .outline {
                        TicketShape()
                            .strokeBorder(Color.mimiOnDark.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [5, 5]))
                    }
                }
                .contentShape(TicketShape())
                .pressable(configuration.isPressed)
        }
    }
}
