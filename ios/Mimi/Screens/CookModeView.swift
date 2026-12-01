import SwiftUI
import MimiCore

/// Full-screen, one step at a time, big type, screen stays awake. Swipe or tap Next.
struct CookModeView: View {
    let meal: Meal
    let servings: Int

    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @State private var step = 0
    @State private var showIngredients = false

    private var steps: [String] { meal.steps }
    private var isDone: Bool { step >= steps.count }

    var body: some View {
        VStack(spacing: Space.lg) {
            topBar
            progress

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
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        // Hands are busy: the screen shouldn't lock mid-recipe.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .sensoryFeedback(.selection, trigger: step)
        .onChange(of: step) { _, new in
            if new == steps.count { SoundEffects.shared.play(.stamp) }
        }
        .sheet(isPresented: $showIngredients) {
            CookIngredientsSheet(meal: meal, servings: servings)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close cook mode")
            Spacer()
            Text(meal.name)
                .mimiText(.label)
                .lineLimit(1)
            Spacer()
            Button { showIngredients = true } label: {
                Image(systemName: "list.bullet")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Ingredients for \(servings) serving\(servings == 1 ? "" : "s")")
        }
        .foregroundStyle(Color.mimiOnDark)
        .padding(.top, Space.sm)
    }

    private var progress: some View {
        HStack(spacing: 4) {
            ForEach(steps.indices, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.2))
                    .frame(height: 4)
            }
        }
        .animation(.snappy, value: step)
        .accessibilityHidden(true)
    }

    private func stepPage(_ index: Int) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.lg) {
                Text("STEP \(index + 1) OF \(steps.count)")
                    .mimiText(.receiptCaps)
                    .foregroundStyle(Color.mimiHighlight)
                Text(steps[index])
                    .font(.custom(MimiFont.serif, size: 30, relativeTo: .title))
                    .lineSpacing(4)
                    .foregroundStyle(Color.mimiOnDark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Space.xxl)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Step \(index + 1) of \(steps.count). \(steps[index])")
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var donePage: some View {
        VStack(spacing: Space.md) {
            Spacer()
            TomatoMark(size: 120)
            Text("Enjoy dinner.")
                .font(.custom(MimiFont.chunky, size: 36, relativeTo: .largeTitle))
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
            }
            Button(isDone ? "Done" : step == steps.count - 1 ? "Finish" : "Next") {
                if isDone {
                    // Tonight's dinner is cooked: close out the evening's list.
                    appState.finishDinner(meal.id)
                    dismiss()
                } else {
                    step += 1
                }
            }
            .buttonStyle(TonightButtonStyle(kind: .primary))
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
