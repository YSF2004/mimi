import SwiftUI
import MimiCore

/// The dish: one page whether you came from Choice or Browse. What it costs a serving (the same
/// terms as the pick), what's in it, how to make it, and one button: Make my list.
struct MealDetailView: View {
    let mealId: String

    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    @State private var phase: LoadPhase<Meal?> = .loading
    @State private var attempt = 0
    @State private var cookingMeal: Meal?
    /// The height you can see above the button bar, and the height of the price facts under the
    /// photo: the photo is sized from these so the page rests on a clean edge.
    @State private var viewport: CGFloat = 0
    /// The whole screen's height, bars included; the photo's limits are shares of it.
    @State private var screen: CGFloat = 0
    @State private var factsHeight: CGFloat = 0

    /// The meal is already in memory, so the dish shows on the first frame of the zoom instead of
    /// a loading page; the repository's answer then lands in the same branch.
    private var shown: LoadPhase<Meal?> {
        if case .loading = phase, let local = appState.meals.first(where: { $0.id == mealId }) {
            return .loaded(local)
        }
        return phase
    }

    private var hasHero: Bool {
        if case .loaded(.some) = shown { return true }
        return false
    }

    var body: some View {
        Group {
            switch shown {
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
                            icon: appState.isSaved(mealId) ? .heartFill : .heart
                        )
                        .pop(trigger: appState.isSaved(mealId))
                    } else {
                        MiIcon(appState.isSaved(mealId) ? .heartFill : .heart, size: 20)
                            .foregroundStyle(Color.mimiInk)
                            .pop(trigger: appState.isSaved(mealId))
                    }
                }
                .buttonStyle(MimiPressStyle())
                .sensoryFeedback(.selection, trigger: appState.isSaved(mealId))
                .accessibilityLabel(appState.isSaved(mealId) ? "Remove from saved" : "Save this meal")
                .accessibilityInputLabels(appState.isSaved(mealId) ? ["Unsave", "Remove from saved"] : ["Save", "Save this meal"])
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
                            .scaleEffect(1 + Stretch.rubberBand(pull, limit: 180) / 420, anchor: .bottom)
                    }
                    .containerRelativeFrame(.vertical) { height, _ in heroHeight(height) }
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
                                .font(MimiFont.serif(32, relativeTo: .largeTitle))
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
                            .font(MimiFont.sans(44, .bold, relativeTo: .largeTitle))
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
                    // The store total beside the price a serving, said before the tap, then where
                    // the prices come from; tapping either says how.
                    PriceSourcesButton(summary: priceSourceLabel(meal.ingredients)) {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(appState.storeLine(for: meal))
                                .mimiText(.body)
                                .foregroundStyle(Color.mimiInk)
                                .fixedSize(horizontal: false, vertical: true)
                            priceSourceText(priceSourceLine(meals: [meal]))
                                .mimiText(.bodySmall)
                                .foregroundStyle(Color.mimiInkMuted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.top, Space.xs)
                }
                // Measured so the photo can leave exactly this much room above the button.
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { factsHeight = $0 }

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
        // The scroll view's frame sits inside the safe area and already stops at the button bar;
        // its content starts above it, at the top edge the photo runs under. So what you see is
        // the frame plus that top area.
        .onGeometryChange(for: CGFloat.self) { $0.size.height + $0.safeAreaInsets.top } action: { viewport = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom } action: { screen = $0 }
        // The one thing to do with a dish, always in reach. Cooking sits under the steps.
        .safeAreaInset(edge: .bottom, spacing: 0) { actionBar(meal) }
        .fullScreenCover(item: $cookingMeal) { CookModeView(meal: $0, servings: appState.servings) }
    }

    /// The soft edge above the button bar.
    private static let fade = Space.xl

    /// The photo reaches down so the price facts end just above the button bar's soft edge and
    /// the description starts under the bar: at rest the page ends on a clean edge, never on a
    /// half-faded line. Kept between 45% and 72% of the screen (very large text scrolls instead);
    /// 60% until the first measure. The screen is measured, not taken from the container: from
    /// iOS 26 the container stops at the button bar, which made 72% of it too short for the photo.
    private func heroHeight(_ container: CGFloat) -> CGFloat {
        guard viewport > 0, factsHeight > 0, screen > 0 else { return max(380, container * 0.6) }
        // The card overlaps the photo by its corner radius, then pads its top; the description
        // follows the facts after the card's spacing, which is also the fade's height.
        let fit = viewport - Space.xxl - factsHeight - Space.xl + Radius.card
        return min(max(fit, screen * 0.45), screen * 0.72)
    }

    private func actionBar(_ meal: Meal) -> some View {
        let isOnList = appState.chosenMealId == meal.id
        let zoomId = "list-dish-\(router.tab)-\(meal.id)"
        return Button {
            if isOnList {
                router.open(.list, zoomingFrom: zoomId)
            } else {
                SoundEffects.shared.play(.pop)
                router.listMade(offerReminder: appState.choose(meal.id), zoomingFrom: zoomId)
            }
        } label: {
            Text(isOnList ? "On your list · Open it" : "Make my list")
        }
        .buttonStyle(PrimaryButtonStyle())
        .listButtonVoiceNames(isOnList: isOnList)
        .sheetZoomSource(zoomId, cornerRadius: TicketShape().radius)
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.sm)
        .padding(.bottom, Space.sm)
        .background {
            // Solid behind the buttons, with a soft fade above them so the page slides under
            // instead of meeting a hard edge.
            Color.mimiBg
                .overlay(alignment: .top) {
                    LinearGradient(colors: [Color.mimiBg.opacity(0), Color.mimiBg], startPoint: .top, endPoint: .bottom)
                        .frame(height: Self.fade)
                        .offset(y: -Self.fade)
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
                        .font(MimiFont.serif(26, relativeTo: .title2))
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.sm)
                    Label { Text("\(meal.steps.count) steps · \(meal.timeMinutes) min") } icon: { MiIcon(.timer, size: 13, relativeTo: .caption) }
                        .font(MimiFont.sans(12, .semibold, relativeTo: .caption))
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
