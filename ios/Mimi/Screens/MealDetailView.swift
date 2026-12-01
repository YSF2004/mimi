import SwiftUI
import MimiCore

struct MealDetailView: View {
    let mealId: String

    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState

    @State private var phase: LoadPhase<(meal: Meal, swap: Meal?)?> = .loading
    @State private var attempt = 0
    @State private var cookingMeal: Meal?

    private var hasHero: Bool {
        if case .loaded(.some) = phase { return true }
        return false
    }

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
        .toolbarBackground(.hidden, for: .navigationBar)
        // Back button and heart sit on the photo once it shows, so they go cream.
        .tint(hasHero ? Color.mimiOnDark : Color.mimiAccent)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    appState.toggleSaved(mealId)
                } label: {
                    Image(systemName: appState.isSaved(mealId) ? "heart.fill" : "heart")
                        .foregroundStyle(hasHero ? Color.mimiOnDark : Color.mimiAccent)
                }
                .accessibilityLabel(appState.isSaved(mealId) ? "Remove from saved" : "Save this meal")
            }
        }
        .task(id: "\(mealId)-\(attempt)-\(appState.effectivePreferences.hashValue)-\(appState.pricesVersion)-\(appState.pantry.hashValue)") {
            do {
                guard let meal = try await repository.meal(id: mealId) else {
                    phase = .loaded(nil)
                    return
                }
                let swap = try await repository.bestSwap(for: meal, preferences: appState.effectivePreferences, pantry: appState.pantry)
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
            VStack(spacing: -Radius.card) {
                // Food first: a tall hero with the meal's name set over it.
                MealPhotoView(meal: meal, monogramSize: 72)
                    .frame(height: 380)
                    .overlay {
                        LinearGradient(
                            stops: [
                                .init(color: Color.mimiSurfaceInverse.opacity(0.45), location: 0),
                                .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.3),
                                .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.5),
                                .init(color: Color.mimiSurfaceInverse.opacity(0.85), location: 1),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(meal.craving.label.uppercased())
                                .mimiText(.receiptCaps)
                                .foregroundStyle(Color.mimiHighlight)
                            Text(meal.name)
                                .font(.custom(MimiFont.chunky, size: 32, relativeTo: .largeTitle))
                                .foregroundStyle(Color.mimiOnDark)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                                .accessibilityAddTraits(.isHeader)
                        }
                        .padding(.horizontal, Space.xl)
                        .padding(.bottom, Radius.card + Space.lg)
                    }
                    .overlay(alignment: .topTrailing) {
                        if case .asset = meal.photo {
                            Text("Illustrative photo")
                                .mimiText(.receipt)
                                .foregroundStyle(Color.mimiOnDark)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.mimiSurfaceInverse.opacity(0.55), in: Capsule())
                                .padding(.top, 60)
                                .padding(.trailing, Space.md)
                        }
                    }

            VStack(alignment: .leading, spacing: Space.xl) {
                VStack(alignment: .leading, spacing: 6) {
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
                    NavigationLink(value: CompareRoute(originalId: meal.id)) {
                        InsightCard(
                            tone: .dark,
                            eyebrow: "Mimi pick · Save \(Format.money(comparison.priceSavingsCents))",
                            title: "Swap for \(swap.name.lowercased()) tonight",
                            subtitle: "Keep \(comparison.proteinRetainedPct)% of the protein · \(swap.timeMinutes) min",
                            showsChevron: true
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    InsightCard(
                        tone: .mint,
                        eyebrow: "Mimi tip",
                        title: "This is already a strong pick",
                        subtitle: "No cheaper swap keeps enough protein tonight."
                    )
                }

                if swap != nil {
                    NavigationLink(value: CompareRoute(originalId: meal.id)) {
                        Text("Compare both meals")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }

                ingredientsSection(scaled)

                stepsSection(meal)

                VStack(alignment: .leading, spacing: Space.xs) {
                    SourceLabel(text: meal.priceSource)
                    AllergenNote()
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.xxl)
            .padding(.bottom, Space.xxl)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.mimiBg,
                in: UnevenRoundedRectangle(topLeadingRadius: Radius.card, topTrailingRadius: Radius.card, style: .continuous)
            )
            }
        }
        .ignoresSafeArea(edges: .top)
        .fullScreenCover(item: $cookingMeal) { CookModeView(meal: $0, servings: appState.servings) }
    }

    @ViewBuilder
    private func stepsSection(_ meal: Meal) -> some View {
        if !meal.steps.isEmpty {
            VStack(alignment: .leading, spacing: Space.md) {
                Text("How to make it")
                    .mimiText(.heading)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(meal.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: Space.md) {
                        Text("\(index + 1)")
                            .mimiText(.receiptCaps)
                            .foregroundStyle(Color.mimiAccent)
                            .frame(width: 18, alignment: .leading)
                        Text(step)
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
                Button {
                    cookingMeal = meal
                } label: {
                    Label("Start cooking", systemImage: "frying.pan")
                }
                .buttonStyle(PrimaryButtonStyle(tone: .ink))
                .padding(.top, Space.sm)

                let planned = appState.weekPlan.contains(meal.id)
                Button {
                    if appState.addToWeek(meal.id, replacing: meal.id) {
                        SoundEffects.shared.play(.pop)
                    }
                } label: {
                    Label(
                        planned ? "In this week’s plan" : "Add to this week",
                        systemImage: planned ? "checkmark.circle.fill" : "calendar.badge.plus"
                    )
                    .mimiText(.label)
                    .foregroundStyle(planned ? Color.mimiAccent : Color.mimiAction)
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(MimiPressStyle())
                .disabled(planned || appState.weekPlan.isFull)
                .sensoryFeedback(.success, trigger: planned) { _, now in now }
            }
        }
    }

    private func ingredientsSection(_ scaled: ScaledMeal) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Ingredients")
                    .mimiText(.heading)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("For \(scaled.servings) serving\(scaled.servings == 1 ? "" : "s")")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            VStack(spacing: 0) {
                ForEach(Array(scaled.ingredients.enumerated()), id: \.element.id) { index, item in
                    if index > 0 { Divider().overlay(Color.mimiLine) }
                    HStack(alignment: .firstTextBaseline, spacing: Space.md) {
                        Text(item.ingredient.name)
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiInk)
                            .lineLimit(1)
                        Spacer()
                        Text(Format.quantity(item.quantity, unit: item.ingredient.unit))
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                    }
                    .padding(.vertical, Space.md)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, Space.lg)
            .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
        }
    }
}
