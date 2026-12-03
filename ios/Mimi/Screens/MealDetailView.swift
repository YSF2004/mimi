import SwiftUI
import MimiCore

struct MealDetailView: View {
    let mealId: String

    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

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
        .task(id: "\(mealId)-\(attempt)-\(appState.effectivePreferences.hashValue)-\(appState.pricesVersion)-\(appState.pantry.hashValue)") {
            do {
                guard let meal = try await repository.meal(id: mealId) else {
                    phase = .loaded(nil)
                    return
                }
                let swap = try await repository.bestSwap(for: meal, preferences: appState.effectivePreferences, pantry: appState.pantry)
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
                            HStack(alignment: .firstTextBaseline) {
                                Text(meal.craving.label.uppercased())
                                    .mimiText(.receiptCaps)
                                    .foregroundStyle(Color.mimiHighlight)
                                Spacer(minLength: Space.sm)
                                if case .asset(let name) = meal.photo, !RealPhotos.assetNames.contains(name) {
                                    Text("Illustrative photo")
                                        .font(.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2))
                                        .foregroundStyle(Color.mimiOnDark.opacity(0.85))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.mimiSurfaceInverse.opacity(0.55), in: Capsule())
                                }
                            }
                            // Two small labels sharing one line over the photo.
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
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
                VStack(alignment: .leading, spacing: 6) {
                    Text(meal.description)
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInkMuted)
                }

                VStack(spacing: 0) {
                    // Price leads: it's why you're here. Its source and date sit right under it.
                    HStack {
                        StatView(
                            value: Format.money(scaled.priceCents),
                            label: scaled.servings > 1 ? "\(scaled.servings) servings" : "a serving"
                        )
                        StatView(value: "\(Format.number(scaled.proteinG))g", label: "protein")
                        StatView(value: "\(scaled.kcal)", label: "kcal")
                    }
                    .padding(.top, Space.lg)

                    Text(compactPriceSourceLabel([meal]))
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, Space.sm)
                        .padding(.bottom, Space.lg)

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
                            eyebrow: "Mimi pick · \(comparison.priceSavingsPct)% less",
                            title: "Swap for \(swap.name.lowercased()) tonight",
                            subtitle: (proteinGainG(meal, swap) > 0
                                ? "\(proteinDelta(meal, swap)) more protein"
                                : "Keep \(comparison.proteinRetainedPct)% of the protein") + " · \(swap.timeMinutes) min",
                            showsChevron: true
                        )
                    }
                    .buttonStyle(.plain)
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
        // The two things you do with a dish, always in reach: shop for it, then cook it.
        .safeAreaInset(edge: .bottom, spacing: 0) { actionBar(meal) }
        .fullScreenCover(item: $cookingMeal) { CookModeView(meal: $0, servings: appState.servings) }
    }

    private func actionBar(_ meal: Meal) -> some View {
        // Side by side normally; stacked at accessibility sizes so neither label breaks mid-word.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.sm))
            : AnyLayout(HStackLayout(spacing: Space.sm))
        return layout {
            Button {
                SoundEffects.shared.play(.pop)
                appState.choose(meal.id, comparedTo: meal.id)
            } label: {
                Label {
                    Text("Make my list")
                } icon: {
                    Image("tab-list-fill")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                }
            }
            .buttonStyle(PrimaryButtonStyle())

            Button {
                cookingMeal = meal
            } label: {
                Label { Text("Cook") } icon: { MiIcon(.cookFill, size: 18) }
            }
            .buttonStyle(PrimaryButtonStyle(tone: .ink))
            .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 150)
        }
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
                    Label("\(meal.steps.count) steps · \(meal.timeMinutes) min", systemImage: "clock")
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

                let planned = appState.weekPlan.contains(meal.id)
                Button {
                    if appState.addToWeek(meal.id, replacing: meal.id) {
                        SoundEffects.shared.play(.pop)
                    }
                } label: {
                    Label {
                        Text(planned ? "In this week’s plan" : "Add to this week")
                    } icon: {
                        MiIcon(planned ? .weekAdded : .weekAdd, size: 18, relativeTo: .subheadline)
                    }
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
                Image(systemName: systemImage).font(.system(size: 15, weight: .bold))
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
            .font(.custom("IBMPlexMono-SemiBold", size: 12, relativeTo: .caption))
            .foregroundStyle(isTime ? Color.mimiInk : Color.mimiAction)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(isTime ? Color.mimiHighlight.opacity(0.3) : Color.mimiAction.opacity(0.12), in: Capsule())
    }
}
