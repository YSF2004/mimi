import SwiftUI
import MimiCore

/// Cook mode: one big step at a time, with the dish behind it, what this step needs, and
/// timers you start by tapping a time. The screen stays awake. Ends with "Dinner's ready".
struct CookModeView: View {
    let meal: Meal
    let servings: Int

    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var showIngredients = false
    @State private var timers: [CookTimer] = []
    /// Timers that have rung. State, so their buttons stop saying "running" the moment they do.
    @State private var finished: Set<UUID> = []

    private var steps: [String] { meal.steps }
    private var isDone: Bool { step >= steps.count }

    var body: some View {
        VStack(spacing: Space.md) {
            topBar
            progress
            if !timers.isEmpty { timerStrip }

            TabView(selection: $step) {
                ForEach(steps.indices, id: \.self) { index in
                    stepPage(index).tag(index)
                }
                donePage.tag(steps.count)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.snappy, value: step)

            controls
        }
        .padding(.horizontal, Space.xl)
        .padding(.bottom, Space.lg)
        .background {
            // The dish, dimmed, behind everything: you're cooking *that*.
            MealPhotoView(meal: meal, monogramSize: 80)
                .blur(radius: 18)
                .overlay(Color.mimiSurfaceInverse.opacity(0.84))
                .ignoresSafeArea()
                .accessibilityHidden(true)
        }
        // Hands are busy: the screen shouldn't lock mid-recipe.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .sensoryFeedback(.selection, trigger: step)
        .onChange(of: step) { _, new in
            guard new == steps.count else { return }
            SoundEffects.shared.play(.stamp)
            // Dinner's ready: rung timers have done their job.
            withAnimation(.snappy) { timers.removeAll { finished.contains($0.id) } }
        }
        .sheet(isPresented: $showIngredients) {
            CookIngredientsSheet(meal: meal, servings: servings)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack(spacing: Space.md) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 40, height: 40)
                    .background(Color.mimiOnDark.opacity(0.12), in: Circle())
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityLabel("Close cook mode")

            MealPhotoView(meal: meal, monogramSize: 14)
                .frame(width: 32, height: 32)
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(meal.name)
                .font(.custom(MimiFont.serif, size: 16, relativeTo: .headline))
                .lineLimit(1)
            Spacer(minLength: 0)

            Button { showIngredients = true } label: {
                Label("Ingredients", systemImage: "list.bullet")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 40, height: 40)
                    .background(Color.mimiOnDark.opacity(0.12), in: Circle())
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityLabel("Ingredients for \(servings) serving\(servings == 1 ? "" : "s")")
        }
        .foregroundStyle(Color.mimiOnDark)
        .padding(.top, Space.sm)
    }

    private var progress: some View {
        HStack(spacing: 4) {
            ForEach(steps.indices, id: \.self) { index in
                Capsule()
                    .fill(index < step || isDone ? Color.mimiHighlight : index == step ? Color.mimiOnDark : Color.mimiOnDark.opacity(0.2))
                    .frame(height: 5)
            }
        }
        .animation(.snappy, value: step)
        .accessibilityHidden(true)
    }

    // MARK: A step

    private func stepPage(_ index: Int) -> some View {
        let text = steps[index]
        let scaled = scaleMeal(meal, servings: servings)
        let needs = ingredientsMentioned(in: text, meal: meal).compactMap { ingredient in
            scaled.ingredients.first { $0.ingredient.id == ingredient.id }
        }
        let cues = stepCues(text)

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.lg) {
                HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                    Text("\(index + 1)")
                        .font(.custom(MimiFont.chunky, size: 84, relativeTo: .largeTitle))
                        .foregroundStyle(Color.mimiActionFill)
                    Text("OF \(steps.count)")
                        .mimiText(.eyebrow)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.6))
                }
                .accessibilityHidden(true)

                Text(highlighted(text))
                    .font(.custom(MimiFont.serif, size: 28, relativeTo: .title))
                    .lineSpacing(5)
                    .foregroundStyle(Color.mimiOnDark)
                    .fixedSize(horizontal: false, vertical: true)

                // Tap a time to start a timer; temperatures are shown as a reminder.
                if !cues.isEmpty {
                    FlowRow(spacing: Space.sm) {
                        ForEach(cues, id: \.self) { cue in cueButton(cue, step: index) }
                    }
                }

                if !needs.isEmpty {
                    VStack(alignment: .leading, spacing: Space.sm) {
                        Text("FOR THIS STEP")
                            .mimiText(.eyebrow)
                            .foregroundStyle(Color.mimiOnDark.opacity(0.85))
                        ForEach(needs) { item in
                            HStack {
                                Text(item.ingredient.name)
                                    .mimiText(.body)
                                Spacer()
                                Text(Format.quantity(item.quantity, unit: item.ingredient.unit))
                                    .font(.custom("BricolageGrotesque-Medium", size: 14, relativeTo: .subheadline))
                                    .foregroundStyle(Color.mimiHighlight)
                            }
                            .foregroundStyle(Color.mimiOnDark)
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(Space.lg)
                    .background(Color.mimiOnDark.opacity(0.08), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Space.md)
            .padding(.bottom, Space.xl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Step \(index + 1) of \(steps.count)")
    }

    private func highlighted(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        for range in stepHighlightRanges(text, terms: stepHighlightTerms(meal)) {
            if let attributed = Range(range, in: result) {
                result[attributed].foregroundColor = Color.mimiHighlight
            }
        }
        return result
    }

    @ViewBuilder
    private func cueButton(_ cue: StepCue, step index: Int) -> some View {
        if let seconds = cue.seconds {
            let running = timers.contains { $0.step == index && $0.label == cue.text && !finished.contains($0.id) }
            Button {
                startTimer(seconds: seconds, label: cue.text, step: index)
            } label: {
                Label(running ? "\(cue.text) · running" : "Start \(cue.text) timer", systemImage: running ? "timer" : "play.fill")
                    .font(.custom("BricolageGrotesque-SemiBold", size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.mimiSurfaceInverse)
                    .padding(.horizontal, Space.lg)
                    .frame(minHeight: 44)
                    .background(Color.mimiHighlight.opacity(running ? 0.6 : 1), in: Capsule())
            }
            .buttonStyle(MimiPressStyle())
            .disabled(running)
        } else {
            Label { Text(cue.text) } icon: { MiIcon(.flame, size: 16, relativeTo: .subheadline) }
                .font(.custom("BricolageGrotesque-SemiBold", size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.mimiOnDark)
                .padding(.horizontal, Space.lg)
                .frame(minHeight: 44)
                .background(Color.mimiActionFill.opacity(0.35), in: Capsule())
                .accessibilityLabel("Cook to \(cue.text)")
        }
    }

    // MARK: Timers

    private func startTimer(seconds: Int, label: String, step index: Int) {
        let timer = CookTimer(label: label, step: index, seconds: seconds)
        withAnimation(.snappy) { timers.append(timer) }
        SoundEffects.shared.play(.tick)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard timers.contains(where: { $0.id == timer.id }) else { return }
            withAnimation(.snappy) { _ = finished.insert(timer.id) }
            SoundEffects.shared.play(.stamp)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            UIAccessibility.post(notification: .announcement, argument: "Timer done: \(label), step \(index + 1)")
        }
    }

    private var timerStrip: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Space.sm) {
                    ForEach(timers) { timer in
                        TimerPill(timer: timer, now: context.date) {
                            withAnimation(.snappy) { timers.removeAll { $0.id == timer.id } }
                        }
                    }
                }
            }
        }
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: Done

    private var donePage: some View {
        let todaysSaving = appState.ledger.entries.last {
            $0.swapId == meal.id && Calendar.current.isDateInToday($0.date)
        }?.savedCents

        return VStack(spacing: Space.md) {
            Spacer()
            ZStack {
                if step == steps.count && !reduceMotion { Confetti() }
                TomatoMark(size: 120)
                    .keyframeAnimator(initialValue: 1.0, trigger: step == steps.count) { view, scale in
                        view.scaleEffect(scale)
                    } keyframes: { _ in
                        SpringKeyframe(1.15, duration: 0.16, spring: .snappy)
                        SpringKeyframe(1.0, duration: 0.28, spring: .smooth)
                    }
            }
            .frame(height: 200)
            Text("Dinner’s ready")
                .font(.custom(MimiFont.chunky, size: 40, relativeTo: .largeTitle))
                .foregroundStyle(Color.mimiOnDark)
            Text("You made \(meal.name.lowercased()).")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.75))
            if let todaysSaving, todaysSaving > 0 {
                Text("About \(Format.approxMoney(todaysSaving)) saved by cooking this")
                    .font(.custom("BricolageGrotesque-SemiBold", size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.mimiSurfaceInverse)
                    .padding(.horizontal, Space.md)
                    .padding(.vertical, 6)
                    .background(Color.mimiHighlight, in: Capsule())
                    .padding(.top, Space.sm)
            }
            WeekDots(days: appState.swapWeek)
                .padding(.top, Space.lg)
            // The loop's next turn: tomorrow's pick, named now.
            if let next = appState.tomorrowsPick {
                Text("Tomorrow: \(next.swap.name.lowercased())")
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiOnDark)
                    .padding(.top, Space.sm)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    private var controls: some View {
        HStack(spacing: Space.md) {
            if step > 0 && !isDone {
                Button("Back") { step -= 1 }
                    .buttonStyle(TonightButtonStyle(kind: .outline))
                    .frame(maxWidth: 120)
            }
            Button(isDone ? "Done" : step == steps.count - 1 ? "Finish" : "Next step") {
                if isDone {
                    // Tonight's dinner is cooked: close out the evening's list.
                    appState.finishDinner(meal.id)
                    dismiss()
                } else {
                    step += 1
                }
            }
            .buttonStyle(TonightButtonStyle(kind: .primary, icon: isDone || step == steps.count - 1 ? .system("checkmark") : .arrow))
        }
    }
}

/// A running kitchen timer, tied to the step that started it.
private struct CookTimer: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let step: Int
    let seconds: Int
    let end: Date

    init(label: String, step: Int, seconds: Int) {
        self.label = label
        self.step = step
        self.seconds = seconds
        self.end = .now.addingTimeInterval(TimeInterval(seconds))
    }

    func remaining(at now: Date) -> Int { max(0, Int(end.timeIntervalSince(now).rounded(.up))) }
    func isFinished(at now: Date) -> Bool { remaining(at: now) == 0 }
}

/// "STEP 3 · 2:41" with a ring that empties; turns tomato and says Done when it's up.
private struct TimerPill: View {
    let timer: CookTimer
    let now: Date
    let onClose: () -> Void

    var body: some View {
        let left = timer.remaining(at: now)
        let done = left == 0
        HStack(spacing: Space.sm) {
            ZStack {
                Circle().stroke(Color.mimiOnDark.opacity(0.2), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: done ? 1 : CGFloat(left) / CGFloat(max(timer.seconds, 1)))
                    .stroke(done ? Color.mimiOnDark : Color.mimiHighlight, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: left)
            }
            .frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text("STEP \(timer.step + 1)")
                    .font(.custom("BricolageGrotesque-Medium", size: 11, relativeTo: .caption2))
                    .opacity(0.7)
                Text(done ? "Ready" : String(format: "%d:%02d", left / 60, left % 60))
                    .font(.custom("BricolageGrotesque-SemiBold", size: 16, relativeTo: .headline))
                    .monospacedDigit()
            }
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(done ? "Dismiss timer" : "Cancel timer")
        }
        .foregroundStyle(Color.mimiOnDark)
        .padding(.leading, Space.md)
        .padding(.vertical, 6)
        .background(done ? Color.mimiActionFill : Color.mimiOnDark.opacity(0.12), in: Capsule())
        .scaleEffect(done ? 1.05 : 1)
        .animation(.snappy, value: done)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(done ? "Step \(timer.step + 1) timer done" : "Step \(timer.step + 1) timer, \(left / 60) minutes \(left % 60) seconds left")
    }
}

/// Little tomatoes, herbs and yolks falling once when dinner's ready.
private struct Confetti: View {
    @State private var fall = false
    private let pieces: [(x: CGFloat, delay: Double, color: Color, size: CGFloat, spin: Double)] = (0..<26).map { i in
        let colors: [Color] = [.mimiActionFill, .mimiHighlight, .mimiAccentFill, .mimiOnDark]
        return (CGFloat((i * 37) % 100) / 100, Double(i % 7) * 0.06, colors[i % colors.count], CGFloat(6 + (i * 5) % 8), Double((i * 47) % 360))
    }

    var body: some View {
        GeometryReader { geo in
            ForEach(pieces.indices, id: \.self) { i in
                let piece = pieces[i]
                RoundedRectangle(cornerRadius: piece.size / 3)
                    .fill(piece.color)
                    .frame(width: piece.size, height: piece.size * 1.4)
                    .rotationEffect(.degrees(fall ? piece.spin + 240 : piece.spin))
                    .position(x: geo.size.width * piece.x, y: fall ? geo.size.height + 40 : -30)
                    .opacity(fall ? 0 : 1)
                    .animation(.easeIn(duration: 1.6).delay(piece.delay), value: fall)
            }
        }
        .frame(width: 320, height: 260)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { fall = true }
    }
}

/// Lays chips out in a row, wrapping onto new lines as needed.
private struct FlowRow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// The scaled ingredient list, one tap away while cooking.
private struct CookIngredientsSheet: View {
    let meal: Meal
    let servings: Int

    var body: some View {
        let scaled = scaleMeal(meal, servings: servings)
        NavigationStack {
            List(scaled.ingredients, id: \.ingredient.id) { item in
                HStack {
                    Text(item.ingredient.name)
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInk)
                    Spacer()
                    Text(Format.quantity(item.quantity, unit: item.ingredient.unit))
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                }
                .listRowBackground(Color.mimiSurface)
                .accessibilityElement(children: .combine)
            }
            .scrollContentBackground(.hidden)
            .background(Color.mimiBg)
            .navigationTitle("For \(servings) serving\(servings == 1 ? "" : "s")")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
