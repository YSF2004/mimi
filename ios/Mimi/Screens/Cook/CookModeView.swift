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
            .animation(Motion.settle, value: step)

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
            withAnimation(Motion.settle) { timers.removeAll { finished.contains($0.id) } }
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
                    .symbolSize(16, weight: .bold)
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
                .font(MimiFont.serif(16, relativeTo: .headline))
                .lineLimit(1)
            Spacer(minLength: 0)

            Button { showIngredients = true } label: {
                Label("Ingredients", systemImage: "list.bullet")
                    .labelStyle(.iconOnly)
                    .symbolSize(16, weight: .bold)
                    .frame(width: 40, height: 40)
                    .background(Color.mimiOnDark.opacity(0.12), in: Circle())
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityLabel("Ingredients for \(servings) serving\(servings == 1 ? "" : "s")")
            .accessibilityInputLabels(["Ingredients"])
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
        .animation(Motion.settle, value: step)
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
                        .font(MimiFont.sans(84, .bold, relativeTo: .largeTitle))
                        // Cream, not tomato: tomato is kept for Next step.
                        .foregroundStyle(Color.mimiOnDark)
                    Text("OF \(steps.count)")
                        .mimiText(.eyebrow)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.6))
                }
                .accessibilityHidden(true)

                Text(highlighted(text))
                    .font(MimiFont.serif(28, .regular, relativeTo: .title))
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
                                    .font(MimiFont.sans(14, .medium, relativeTo: .subheadline))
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
                    .font(MimiFont.sans(15, .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Color.mimiSurfaceInverse)
                    .padding(.horizontal, Space.lg)
                    .frame(minHeight: 44)
                    .background(Color.mimiHighlight.opacity(running ? 0.6 : 1), in: Capsule())
            }
            .buttonStyle(MimiPressStyle())
            .disabled(running)
        } else {
            Label { Text(cue.text) } icon: { MiIcon(.flameCream, size: 16, relativeTo: .subheadline) }
                .font(MimiFont.sans(15, .semibold, relativeTo: .subheadline))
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
        withAnimation(Motion.settle) { timers.append(timer) }
        SoundEffects.shared.play(.tick)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard timers.contains(where: { $0.id == timer.id }) else { return }
            withAnimation(Motion.settle) { _ = finished.insert(timer.id) }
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
                            withAnimation(Motion.settle) { timers.removeAll { $0.id == timer.id } }
                        }
                    }
                }
            }
        }
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: Done

    private var donePage: some View {
        VStack(spacing: Space.md) {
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
            Text("Ready to eat")
                .font(MimiFont.serif(40, relativeTo: .largeTitle))
                .foregroundStyle(Color.mimiOnDark)
            Text("You made \(meal.name.lowercased()).")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.75))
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
            .buttonStyle(TonightButtonStyle(kind: .primary))
            .accessibilityInputLabels(isDone ? ["Done"] : step == steps.count - 1 ? ["Finish"] : ["Next step", "Next"])
        }
    }
}
