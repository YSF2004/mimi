import SwiftUI
import MimiCore

/// The dish: one page whether you came from Choice or Browse. What it costs a serving (the same
/// terms as the pick), what's in it, how to make it, and one button: Make my list.
struct MealDetailView: View {
    let mealId: String

    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var phase: LoadPhase<Meal?> = .loading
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
                LoadingStateView(label: "Plating up…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(nil):
                EmptyStateView(title: "Not on the menu", message: "That meal isn’t in Mimi’s kitchen anymore.", art: "empty-plate")
            case .loaded(let meal?):
                content(meal)
            }
        }
        .mimiScreen()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        // On the photo, Back and the heart become solid round buttons so they read on any dish.
        .navigationBarBackButtonHidden(hasHero)
        .tint(Color.mimiAccent)
        .toolbar {
            if hasHero {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        HeroCircleIcon(systemImage: "chevron.backward")
                    }
                    .buttonStyle(MimiPressStyle())
                    .accessibilityLabel("Back")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if !appState.isSaved(mealId) { SoundEffects.shared.play(.pop) }
                    appState.toggleSaved(mealId)
                } label: {
                    if hasHero {
                        HeroCircleIcon(
                            icon: appState.isSaved(mealId) ? .heartFill : .heart,
                            tint: appState.isSaved(mealId) ? Color.mimiAction : Color.mimiInk
                        )
                        .pop(trigger: appState.isSaved(mealId))
                    } else {
                        MiIcon(appState.isSaved(mealId) ? .heartFill : .heart, size: 20)
                            .foregroundStyle(Color.mimiAction)
                            .pop(trigger: appState.isSaved(mealId))
                    }
                }
                .buttonStyle(MimiPressStyle())
                .sensoryFeedback(.selection, trigger: appState.isSaved(mealId))
                .accessibilityLabel(appState.isSaved(mealId) ? "Remove from saved" : "Save this meal")
            }
        }
        .task(id: "\(mealId)-\(attempt)-\(appState.pricesVersion)") {
            do {
                phase = .loaded(try await repository.meal(id: mealId))
            } catch {
                phase = .failed
            }
        }
    }

    private func content(_ meal: Meal) -> some View {
        let scaled = scaleMeal(meal, servings: appState.servings)

        return ScrollView {
            VStack(spacing: -Radius.card) {
                // Food first: a tall hero with the meal's name set over it.
                // Full-bleed and tall, like the feed it opens from; pull down and the dish grows.
                MealPhotoView(meal: meal, monogramSize: 72)
                    .visualEffect { content, proxy in
                        let pull = max(0, proxy.frame(in: .scrollView(axis: .vertical)).minY)
                        return content
                            .scaleEffect(1 + pull / 420, anchor: .bottom)
                    }
                    .containerRelativeFrame(.vertical) { height, _ in max(380, height * 0.6) }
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
                            // Just the name over the photo. How the photos were made is said once, in About.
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

            VStack(alignment: .leading, spacing: Space.xl) {
                // The same terms as the pick: one price, a serving, and where it comes from.
                VStack(alignment: .leading, spacing: Space.xs) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(Format.money(meal.priceCentsPerServing))
                            .font(.custom(MimiFont.chunky, size: 44, relativeTo: .largeTitle))
                            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                            .monospacedDigit()
                            .foregroundStyle(Color.mimiInk)
                        Text("a serving")
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiInkMuted)
                    }
                    .accessibilityElement(children: .combine)
                    Text("\(Format.number(meal.proteinG))g protein · \(meal.kcal) kcal · \(meal.timeMinutes) min")
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInk)
                    Text(priceSourceLine(meals: [meal]))
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(meal.description)
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInkMuted)

                ingredientsSection(scaled)

                stepsSection(meal)

                AllergenNote()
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
        // The one thing to do with a dish, always in reach. Cooking sits under the steps.
        .safeAreaInset(edge: .bottom, spacing: 0) { actionBar(meal) }
        .fullScreenCover(item: $cookingMeal) { CookModeView(meal: $0, servings: appState.servings) }
    }

    private func actionBar(_ meal: Meal) -> some View {
        let isOnList = appState.chosenMealId == meal.id
        return Button {
            if isOnList {
                appState.openList(from: "list-dish-\(meal.id)")
            } else {
                SoundEffects.shared.play(.pop)
                appState.listSource = "list-dish-\(meal.id)"
                appState.choose(meal.id)
            }
        } label: {
            // What the list will come to, said before the tap.
            Text(isOnList ? "On your list · Open it" : "Make my list · about \(Format.approxMoney(appState.registerCents(for: meal)))")
        }
        .buttonStyle(PrimaryButtonStyle())
        .zoomSource("list-dish-\(meal.id)")
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.sm)
        .padding(.bottom, Space.sm)
        .background {
            // Solid behind the buttons, with a soft fade above them so the page slides under
            // instead of meeting a hard edge.
            Color.mimiBg
                .overlay(alignment: .top) {
                    LinearGradient(colors: [Color.mimiBg.opacity(0), Color.mimiBg], startPoint: .top, endPoint: .bottom)
                        .frame(height: 36)
                        .offset(y: -36)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    @ViewBuilder
    private func stepsSection(_ meal: Meal) -> some View {
        if !meal.steps.isEmpty {
            VStack(alignment: .leading, spacing: Space.lg) {
                HStack(alignment: .firstTextBaseline) {
                    Text("How to make it")
                        .font(.custom(MimiFont.chunky, size: 26, relativeTo: .title2))
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.sm)
                    Label { Text("\(meal.steps.count) steps · \(meal.timeMinutes) min") } icon: { MiIcon(.timer, size: 13, relativeTo: .caption) }
                        .font(.custom("BricolageGrotesque-SemiBold", size: 12, relativeTo: .caption))
                        .foregroundStyle(Color.mimiInkMuted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.mimiSurface, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.mimiLine))
                }

                // A timeline: tomato step numbers joined by a dotted line, the ingredients in bold,
                // and each step's time and heat pulled out as chips.
                VStack(alignment: .leading, spacing: 0) {
                    let keywords = stepHighlightTerms(meal)
                    ForEach(Array(meal.steps.enumerated()), id: \.offset) { index, step in
                        StepRow(number: index + 1, text: step, isLast: index == meal.steps.count - 1, keywords: keywords)
                    }
                }

                // Read the steps, then cook them one at a time, big and hands-free.
                Button { cookingMeal = meal } label: { Text("Cook it step by step") }
                    .buttonStyle(PrimaryButtonStyle(tone: .ink))
            }
        }
    }

    private func ingredientsSection(_ scaled: ScaledMeal) -> some View {
        @Bindable var appState = appState
        return VStack(alignment: .leading, spacing: Space.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Ingredients")
                    .mimiText(.heading)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                // Servings change the amounts here and on the list; the price stays a serving.
                Text("Servings")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .accessibilityHidden(true)
                ServingsStepper(value: $appState.servings)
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

/// Back and save on the meal photo: a solid cream circle, legible over any dish.
private struct HeroCircleIcon: View {
    var systemImage: String?
    var icon: MimiIcon?
    var tint: Color = .mimiInk

    var body: some View {
        Group {
            if let icon {
                MiIcon(icon, size: 19)
            } else if let systemImage {
                Image(systemName: systemImage).symbolSize(15, weight: .bold)
            }
        }
            .foregroundStyle(tint)
            .frame(width: 36, height: 36)
            .background(Color.mimiSurface.opacity(0.94), in: Circle())
            .cardShadow()
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}

/// One step on the meal page's timeline.
private struct StepRow: View {
    let number: Int
    let text: String
    let isLast: Bool
    let keywords: [String]

    var body: some View {
        HStack(alignment: .top, spacing: Space.md) {
            VStack(spacing: 0) {
                Text("\(number)")
                    .font(.custom(MimiFont.chunky, size: 17, relativeTo: .headline))
                    .foregroundStyle(Color.mimiOnDark)
                    .frame(width: 34, height: 34)
                    .background(Color.mimiActionFill, in: Circle())
                if !isLast {
                    VerticalLine()
                        .stroke(Color.mimiAction.opacity(0.4), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [0.1, 7]))
                        .frame(width: 3)
                        .frame(maxHeight: .infinity)
                        .padding(.vertical, 6)
                }
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Space.sm) {
                Text(highlighted)
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInk)
                    .fixedSize(horizontal: false, vertical: true)
                let cues = stepCues(text)
                if !cues.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(cues, id: \.self) { StepCueChip(cue: $0) }
                    }
                }
            }
            .padding(.top, 6)
            .padding(.bottom, isLast ? 0 : Space.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // So the dotted line runs the full height of the step's text.
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(number). \(text)")
    }

    private var highlighted: AttributedString {
        var result = AttributedString(text)
        for range in stepHighlightRanges(text, terms: keywords) {
            if let attributed = Range(range, in: result) {
                result[attributed].font = .custom("BricolageGrotesque-SemiBold", size: 15, relativeTo: .body)
            }
        }
        return result
    }
}

private struct VerticalLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        }
    }
}

/// "2–3 min" on butter-yellow, "145°F" on tomato: the numbers a cook glances back for.
private struct StepCueChip: View {
    let cue: StepCue

    var body: some View {
        let isTime: Bool = { if case .time = cue { return true }; return false }()
        Label { Text(cue.text) } icon: { MiIcon(isTime ? .timer : .flame, size: 13, relativeTo: .caption) }
            .font(.custom("BricolageGrotesque-SemiBold", size: 12, relativeTo: .caption))
            .foregroundStyle(isTime ? Color.mimiInk : Color.mimiAction)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(isTime ? Color.mimiHighlight.opacity(0.3) : Color.mimiAction.opacity(0.12), in: Capsule())
    }
}
