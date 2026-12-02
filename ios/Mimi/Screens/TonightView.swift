import SwiftUI
import MimiCore

/// Home: tonight's swap, printed as a receipt. Swipe right to swap, left for another, tap to compare.
/// The screen and the shared image both come from `buildReceipt`.
struct TonightView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var toast: Toast?
    @State private var index = 0
    @State private var shareImage: Image?
    /// Horizontal drag of the receipt card.
    @State private var drag: CGFloat = 0
    /// True while the card is flying off, so a second swipe can't double-commit.
    @State private var isFlying = false
    @State private var compare: CompareRoute?
    @State private var showAbout = false
    @State private var showMonth = false
    @State private var showPantry = false
    @State private var showTakeout = false
    /// First-run hint: a pill plus a little demo nudge of the receipt.
    @State private var showHint = false
    @State private var touched = false

    private let commitDistance: CGFloat = 110

    private var pairs: [SwapPair] { swapPairs(appState.meals, preferences: appState.effectivePreferences, pantry: appState.pantry) }

    private var dateLabel: String {
        Date.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day(.twoDigits)).uppercased()
    }

    var body: some View {
        Group {
            if pairs.isEmpty {
                EmptyStateView(
                    title: "No swaps tonight",
                    message: "Your foods to skip leave no cheaper swap that keeps the protein. Skipping fewer foods opens more options.",
                    actionTitle: "Edit foods to skip",
                    action: { appState.showPreferences = true }
                )
            } else {
                // Starts on today's pick (the same one the widget shows); "Another swap" moves on from there.
                content(pairs[(tonightsIndex(count: pairs.count, on: .now) + index) % pairs.count])
            }
        }
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        // A band of espresso exactly as tall as the status bar, over the scrolling content,
        // so the clock never sits on the food photo or the stats.
        .overlay {
            GeometryReader { geo in
                Color.mimiSurfaceInverse
                    .frame(height: geo.safeAreaInsets.top)
                    .frame(maxHeight: .infinity, alignment: .top)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        // Tonight is set in espresso, so its tab bar is too; the other tabs keep the cream one.
        .toolbarBackground(Color.mimiSurfaceInverse, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .navigationDestination(item: $compare) { CompareView(originalId: $0.originalId) }
        .sheet(isPresented: $showAbout) {
            NavigationStack { AboutView() }
        }
        .sheet(isPresented: $showMonth) {
            NavigationStack { MonthReceiptView() }
        }
        .sheet(isPresented: $showPantry) {
            NavigationStack { PantryView() }
        }
        .sheet(isPresented: $showTakeout) {
            NavigationStack { TakeoutView() }
                .presentationDetents([.medium])
        }
        // Re-runs when setup finishes, so the demo isn't played behind the setup screen.
        .task(id: appState.preferences != nil) { await runSwipeHint() }
        .sensoryFeedback(.success, trigger: appState.ledger.entries.count)
        .sensoryFeedback(.selection, trigger: index)
        .toast($toast)
    }

    private func content(_ pair: SwapPair) -> some View {
        let receipt = buildReceipt(original: pair.original, swap: pair.swap, dateLabel: dateLabel)

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                HStack {
                    Logo(size: 28, tone: .dark)
                    Spacer()
                    Text(dateLabel)
                        .mimiText(.receiptCaps)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.7))
                    Button {
                        appState.showPreferences = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(Color.mimiOnDark)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Goal and foods to skip")
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("Craving \(pair.original.craving.phrase)?")
                        .mimiText(.display)
                        .foregroundStyle(Color.mimiOnDark)
                        .accessibilityAddTraits(.isHeader)
                    Text("Here’s the smarter version.")
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                }

                let summary = appState.ledger.summary(today: .now)
                if summary.swapCount > 0 {
                    Button { showMonth = true } label: {
                        LedgerStrip(summary: summary)
                    }
                    .buttonStyle(MimiPressStyle())
                    .accessibilityHint("Opens this month's savings receipt")
                }

                if showHint {
                    swipeHint
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                swapCard(pair, receipt: receipt)

                TakeoutStrip(swap: pair.swap) { showTakeout = true }

                actions(pair, receipt: receipt)
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .task(id: "\(pair.original.id)-\(pair.swap.id)-\(appState.pricesVersion)") { renderShareImage(pair, receipt: receipt) }
    }

    // MARK: The card

    private func swapCard(_ pair: SwapPair, receipt: Receipt) -> some View {
        VStack(spacing: Space.lg) {
            SwapHero(original: pair.original, swap: pair.swap)
            ReceiptCard(receipt: receipt, footnote: "Swap \(index % pairs.count + 1) of \(pairs.count) · tap to compare", prints: true)
        }
        .overlay(alignment: .top) { stamp }
        .offset(x: reduceMotion ? 0 : drag)
        .rotationEffect(.degrees(reduceMotion ? 0 : Double(drag / 24)), anchor: .bottom)
        .opacity(reduceMotion ? 1 - min(abs(drag) / 300, 0.5) : 1)
        .contentShape(Rectangle())
        .onTapGesture { compare = CompareRoute(originalId: pair.original.id) }
        .simultaneousGesture(
            DragGesture(minimumDistance: 12)
                .onChanged { value in
                    guard !isFlying, abs(value.translation.width) > abs(value.translation.height) else { return }
                    touched = true
                    drag = value.translation.width
                }
                .onEnded { _ in
                    guard !isFlying else { return }
                    if drag > commitDistance {
                        commit(pair)
                    } else if drag < -commitDistance {
                        next()
                    } else {
                        withAnimation(.snappy) { drag = 0 }
                    }
                }
        )
        .accessibilityElement(children: .combine)
        .accessibilityHint("Swipe right to swap, left for another swap. Double-tap to compare.")
        .accessibilityAction(named: "Swap it and build my list") { commit(pair) }
        .accessibilityAction(named: "Another swap") { next() }
        .accessibilityAction(named: "See the full comparison") { compare = CompareRoute(originalId: pair.original.id) }
        // A new id per swap: each receipt "prints" in from the top.
        .id(pair.original.id)
        .transition(
            reduceMotion
                ? .opacity
                : .asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .identity)
        )
    }

    /// "SWAP" or "NEXT", fading in as the card is dragged toward a decision.
    @ViewBuilder private var stamp: some View {
        let strength = min(abs(drag) / commitDistance, 1)
        if drag > 16 {
            stampLabel("SWAP", color: .mimiHighlight, tilt: -8)
                .opacity(strength)
        } else if drag < -16 {
            stampLabel("NEXT", color: .mimiOnDark, tilt: 8)
                .opacity(strength)
        }
    }

    private func stampLabel(_ text: String, color: Color, tilt: Double) -> some View {
        Text(text)
            .font(.custom("IBMPlexMono-SemiBold", size: 20, relativeTo: .title3))
            .tracking(2)
            .foregroundStyle(color)
            .padding(.horizontal, Space.md)
            .padding(.vertical, Space.xs)
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(color, lineWidth: 2))
            .rotationEffect(.degrees(tilt))
            .padding(.top, 110)
            .accessibilityHidden(true)
    }

    // MARK: Decisions

    private func commit(_ pair: SwapPair) {
        guard !isFlying else { return }
        isFlying = true
        dismissHint()
        SoundEffects.shared.play(.print)
        withAnimation(.snappy(duration: 0.25)) { drag = reduceMotion ? 0 : 520 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 220))
            appState.recordSwap(original: pair.original, swap: pair.swap)
            appState.choose(pair.swap.id, comparedTo: pair.original.id)
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) { drag = 0 }
            isFlying = false
        }
    }

    private func next() {
        guard !isFlying else { return }
        isFlying = true
        dismissHint()
        withAnimation(.snappy(duration: 0.22)) { drag = reduceMotion ? 0 : -520 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 200))
            withAnimation(.snappy) {
                drag = 0
                index += 1
            }
            isFlying = false
        }
    }

    // MARK: First-run hint

    private var swipeHint: some View {
        HStack(spacing: Space.sm) {
            Image(systemName: "hand.draw")
                .font(.system(size: 16, weight: .semibold))
                .accessibilityHidden(true)
            Text("Swipe right to swap, left for another")
                .mimiText(.label)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Got it") { dismissHint() }
                .mimiText(.label)
                .underline()
                .frame(minHeight: 44)
        }
        .foregroundStyle(Color.mimiSurfaceInverse)
        .padding(.horizontal, Space.lg)
        .background(Color.mimiHighlight, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// On first launch: show the pill, then nudge the receipt right ("SWAP") and left ("NEXT").
    private func runSwipeHint() async {
        guard appState.preferences != nil, !appState.swipeHintSeen, !pairs.isEmpty else { return }
        try? await Task.sleep(for: .milliseconds(600))
        withAnimation(.snappy) { showHint = true }
        guard !reduceMotion else { return }
        for offset: CGFloat in [72, 0, -72, 0] {
            try? await Task.sleep(for: .milliseconds(offset == 0 ? 380 : 520))
            guard !touched, !isFlying, showHint else { return }
            withAnimation(.snappy(duration: 0.35)) { drag = offset }
        }
    }

    private func dismissHint() {
        guard !appState.swipeHintSeen || showHint else { return }
        withAnimation(.snappy) {
            showHint = false
            // If the demo nudge was mid-way, spring the receipt back (unless a swipe is committing).
            if !isFlying { drag = 0 }
        }
        appState.swipeHintSeen = true
    }

    private func actions(_ pair: SwapPair, receipt: Receipt) -> some View {
        VStack(spacing: Space.md) {
            Button("Swap it · build my list") { commit(pair) }
                .buttonStyle(TonightButtonStyle(kind: .primary))

            HStack(spacing: Space.md) {
                Button("Another swap") { next() }
                    .buttonStyle(TonightButtonStyle(kind: .outline))

                Menu {
                    Button("Keep the original", systemImage: "arrow.uturn.backward") {
                        appState.choose(pair.original.id, comparedTo: pair.original.id)
                    }
                    Button("See the full comparison", systemImage: "list.bullet.rectangle") {
                        compare = CompareRoute(originalId: pair.original.id)
                    }
                    let planned = appState.weekPlan.contains(pair.swap.id)
                    Button {
                        if appState.addToWeek(pair.swap.id, replacing: pair.original.id) {
                            SoundEffects.shared.play(.pop)
                            withAnimation(.snappy) {
                                toast = Toast(message: "Added to this week · \(appState.weekPlan.picks.count) of 7")
                            }
                        }
                    } label: {
                        Label(
                            planned ? "In this week’s plan" : "Add to this week",
                            image: planned ? MimiIcon.weekAdded.rawValue : MimiIcon.weekAdd.rawValue
                        )
                    }
                    .disabled(planned || appState.weekPlan.isFull)
                    Button { showMonth = true } label: { Label("My month’s receipt", image: "tab-list") }
                    Button { showPantry = true } label: { Label("My pantry", image: MimiIcon.pantry.rawValue) }
                    Button("About mimi", systemImage: "info.circle") { showAbout = true }
                    Toggle(isOn: Binding(get: { appState.soundsOn }, set: { appState.soundsOn = $0 })) {
                        Label("Sounds", systemImage: "speaker.wave.2")
                    }
                    if let shareImage {
                        ShareLink(
                            item: shareImage,
                            subject: Text("Tonight’s swap"),
                            message: Text(receipt.shareText),
                            preview: SharePreview("Tonight’s swap", image: shareImage)
                        ) {
                            Label("Share this receipt", systemImage: "square.and.arrow.up")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.mimiOnDark)
                        .frame(width: 48, height: 48)
                        .overlay(Circle().strokeBorder(Color.mimiOnDark.opacity(0.3)))
                        .contentShape(Circle())
                }
                .accessibilityLabel("More options")
            }

            Text("Swipe right to swap · left for another")
                .mimiText(.receipt)
                .foregroundStyle(Color.mimiOnDark.opacity(0.55))
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
    }

    @MainActor
    private func renderShareImage(_ pair: SwapPair, receipt: Receipt) {
        let renderer = ImageRenderer(content: ReceiptPoster(pair: pair, receipt: receipt))
        renderer.scale = ReceiptPoster.renderScale
        if let image = renderer.uiImage {
            shareImage = Image(uiImage: image)
        }
    }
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

/// "Saved so far" running total, swap count and streak, from the person's own swaps.
private struct LedgerStrip: View {
    let summary: LedgerSummary
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            // Three across normally; one under another at accessibility text sizes.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.sm))
                : AnyLayout(HStackLayout(spacing: 0))
            layout {
                stat(Format.money(summary.totalSavedCents), "saved so far", tint: .mimiHighlight)
                stat("\(summary.swapCount)", summary.swapCount == 1 ? "swap" : "swaps", tint: .mimiOnDark)
                stat("\(summary.streakDays)", "night streak", tint: .mimiOnDark)
            }
            Text(estimatedSavingsNote)
                .mimiText(.receipt)
                .foregroundStyle(Color.mimiOnDark.opacity(0.6))
        }
        .padding(Space.lg)
        .background(Color.mimiOnDark.opacity(0.08), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .animation(.snappy, value: summary)
        .accessibilityElement(children: .combine)
    }

    private func stat(_ value: String, _ label: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .mimiText(.data)
                .foregroundStyle(tint)
                .contentTransition(.numericText())
            Text(label)
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiOnDark.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
