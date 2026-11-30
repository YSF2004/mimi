import SwiftUI
import MimiCore

struct MealDetailView: View {
    let mealId: String

    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState

    @State private var phase: LoadPhase<(meal: Meal, swap: Meal?)?> = .loading
    @State private var attempt = 0

    var body: some View {
        Group {
            switch phase {
            case .loading:
                LoadingStateView(label: "Finding tonight's meal…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(nil):
                EmptyStateView(title: "Meal not found", message: "That one isn't on the menu tonight.")
            case .loaded(let loaded?):
                content(meal: loaded.meal, swap: loaded.swap)
            }
        }
        .mimiScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    appState.toggleSaved(mealId)
                } label: {
                    Image(systemName: appState.isSaved(mealId) ? "heart.fill" : "heart")
                        .foregroundStyle(Color.mimiAccent)
                }
                .accessibilityLabel(appState.isSaved(mealId) ? "Remove from saved" : "Save this meal")
            }
        }
        .task(id: "\(mealId)-\(attempt)") {
            phase = .loading
            do {
                guard let meal = try await repository.meal(id: mealId) else {
                    phase = .loaded(nil)
                    return
                }
                let swap = try await repository.bestSwap(for: meal, goal: .protein)
                appState.open(meal.id)
                phase = .loaded((meal: meal, swap: swap))
            } catch {
                phase = .failed
            }
        }
    }

    private func content(meal: Meal, swap: Meal?) -> some View {
        @Bindable var appState = appState
        let scaled = scaleMeal(meal, servings: appState.servings)

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                MealPhotoView(meal: meal, monogramSize: 72)
                    .frame(height: 224)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .cardShadow()

                VStack(alignment: .leading, spacing: 6) {
                    Text(meal.name)
                        .mimiText(.title)
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                    Text(meal.description)
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInkMuted)
                }

                VStack(spacing: 0) {
                    HStack {
                        StatView(value: "\(scaled.kcal)", label: "kcal")
                        StatView(value: "\(Format.number(scaled.proteinG))g", label: "protein")
                        StatView(
                            value: Format.money(scaled.priceCents),
                            label: scaled.servings > 1 ? "\(scaled.servings) servings" : "per serving"
                        )
                    }
                    .padding(.vertical, Space.lg)

                    Divider().overlay(Color.mimiLine)

                    HStack {
                        Text("Servings")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiInk)
                        Spacer()
                        ServingsStepper(value: $appState.servings)
                    }
                    .padding(.vertical, Space.sm)
                }
                .padding(.horizontal, Space.lg)
                .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))

                if let swap {
                    let comparison = compareMeals(meal, swap)
                    InsightCard(
                        tone: .dark,
                        eyebrow: "Mimi pick · Save \(Format.money(comparison.priceSavingsCents))",
                        title: "Swap for \(swap.name.lowercased()) tonight",
                        subtitle: "Keep \(comparison.proteinRetainedPct)% of the protein · \(swap.timeMinutes) min",
                        action: { appState.compare(meal.id) }
                    )
                } else {
                    InsightCard(
                        tone: .mint,
                        eyebrow: "Mimi tip",
                        title: "This is already a strong pick",
                        subtitle: "No cheaper swap keeps enough protein tonight."
                    )
                }

                if swap != nil {
                    Button("Compare both meals") { appState.compare(meal.id) }
                        .buttonStyle(PrimaryButtonStyle())
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    SourceLabel(text: meal.priceSource)
                    AllergenNote()
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.bottom, Space.xxl)
        }
    }
}
