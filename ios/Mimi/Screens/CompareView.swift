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
        .navigationTitle("Compare")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: "\(originalId)-\(attempt)-\(appState.effectivePreferences.hashValue)-\(appState.pricesVersion)-\(appState.pantry.hashValue)") {
            selected = .swap
            let mealId = originalId
            do {
                guard let meal = try await repository.meal(id: mealId) else {
                    phase = .loaded(.noMeal)
                    return
                }
                if let swap = try await repository.bestSwap(for: meal, preferences: appState.effectivePreferences, pantry: appState.pantry) {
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
        let chosen = selected == .original ? original : swap
        let comparison = compareMeals(original, swap)

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.lg) {
                // Food first: the swap, big, with the original as "instead of".
                SwapHero(original: original, swap: swap, eyebrow: "MIMI’S PICK")

                // The two numbers that matter, before the details.
                HStack(spacing: Space.md) {
                    headlineStat(
                        proteinDelta(original, swap),
                        label: proteinGainG(original, swap) > 0 ? "more protein" : "of the protein kept"
                    )
                    headlineStat(
                        Format.money(comparison.priceSavingsCents),
                        label: "saved · \(comparison.priceSavingsPct)% less"
                    )
                }

                Text("Goal · \(appState.effectivePreferences.goal.label)")
                    .mimiText(.eyebrow)
                    .foregroundStyle(Color.mimiAccent)
                    .padding(.horizontal, Space.md)
                    .padding(.vertical, 6)
                    .background(Color.mimiSurfaceAccent, in: Capsule())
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
            }
            .padding(.horizontal, Space.lg)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.lg)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Choose \(chosen.name)") {
                if chosen.id == swap.id {
                    appState.recordSwap(original: original, swap: swap)
                    SoundEffects.shared.play(.print)
                }
                appState.choose(chosen.id, comparedTo: original.id)
            }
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

    private func headlineStat(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.custom(MimiFont.chunky, size: 40, relativeTo: .largeTitle))
                .foregroundStyle(Color.mimiAccent)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(label)
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.lg)
        .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
        .accessibilityElement(children: .combine)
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
