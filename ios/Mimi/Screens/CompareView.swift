import SwiftUI
import MimiCore

struct CompareView: View {
    /// The meal being compared against its best swap.
    let originalId: String

    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState

    private enum Outcome {
        case noMeal
        case noSwap(Meal)
        case pair(original: Meal, swap: Meal)
    }

    @State private var phase: LoadPhase<Outcome> = .loading
    @State private var attempt = 0
    @State private var selected: CompareSide = .swap

    var body: some View {
        Group {
            switch phase {
            case .loading:
                LoadingStateView(label: "Comparing tonight's options…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(.noMeal):
                EmptyStateView(
                    title: "Pick a meal first",
                    message: "Open a meal from Browse to compare it with Mimi's pick.",
                    actionTitle: "Browse meals",
                    action: { appState.selectedTab = .browse }
                )
            case .loaded(.noSwap(let meal)):
                EmptyStateView(
                    title: "Nothing to compare tonight",
                    message: "No swap for \(meal.name.lowercased()) keeps enough protein for less. It's already a strong pick."
                )
            case .loaded(.pair(let original, let swap)):
                content(original: original, swap: swap)
            }
        }
        .mimiScreen()
        .navigationBarTitleDisplayMode(.inline)
        .task(id: "\(originalId)-\(appState.goal.rawValue)-\(attempt)") {
            selected = .swap
            let mealId = originalId
            let goal = appState.goal
            // Changing the goal keeps the current comparison on screen until the new one is in.
            if case .loaded = phase {} else { phase = .loading }
            do {
                guard let meal = try await repository.meal(id: mealId) else {
                    phase = .loaded(.noMeal)
                    return
                }
                if let swap = try await repository.bestSwap(for: meal, goal: goal) {
                    phase = .loaded(.pair(original: meal, swap: swap))
                } else {
                    phase = .loaded(.noSwap(meal))
                }
            } catch {
                phase = .failed
            }
        }
    }

    private func content(original: Meal, swap: Meal) -> some View {
        @Bindable var appState = appState
        let chosen = selected == .original ? original : swap

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.lg) {
                VStack(alignment: .leading, spacing: Space.md) {
                    Text("Goal · \(appState.goal.summary)")
                        .mimiText(.eyebrow)
                        .foregroundStyle(Color.mimiAccent)
                    GoalPicker(goal: $appState.goal)
                    Text("Here’s the math.")
                        .mimiText(.title)
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.horizontal, Space.xs)

                ScoreboardCard(
                    original: original,
                    swap: swap,
                    comparison: compareMeals(original, swap),
                    selected: $selected
                )

                HStack(alignment: .top, spacing: Space.md) {
                    note(original.note, highlighted: false)
                    note(swap.note, highlighted: true)
                }
                .padding(.horizontal, Space.xs)

                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("Why this swap?")
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                    Text(appState.goal.swapExplanation)
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(Space.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.mimiSurfaceAccent, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            }
            .padding(.horizontal, Space.lg)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.lg)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Choose \(chosen.name)") { appState.choose(chosen.id, comparedTo: original.id) }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, Space.lg)
                .padding(.top, Space.xxl)
                .padding(.bottom, Space.lg)
                .background(
                    LinearGradient(
                        stops: [
                            .init(color: Color.mimiBg.opacity(0), location: 0),
                            .init(color: Color.mimiBg, location: 0.35),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
    }

    private func note(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .mimiText(.bodySmall)
            .foregroundStyle(highlighted ? Color.mimiInk : Color.mimiInkMuted)
            .padding(.leading, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(highlighted ? Color.mimiAccent : Color.mimiLine)
                    .frame(width: 2)
            }
    }
}
