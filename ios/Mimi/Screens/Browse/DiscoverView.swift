import SwiftUI
import MimiCore

struct DiscoverView: View {
    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var phase: LoadPhase<[Meal]> = .loading
    @State private var attempt = 0
    @State private var query = ""
    @State private var activeTags: Set<MealTag> = []
    @State private var showAll = false
    @State private var showSaved = false
    @State private var fromKitchen = false
    @FocusState private var searchFocused: Bool

    private let initialVisible = 6

    var body: some View {
        Group {
            switch phase {
            case .loading:
                LoadingStateView(label: "Setting the table…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(let meals):
                content(meals)
            }
        }
        .mimiScreen()
        .toolbar(.hidden, for: .navigationBar)
        // Tonight's list, always one tap away (like a delivery app's cart bar).
        .safeAreaInset(edge: .bottom) { ListBar() }
        .animation(Motion.settle, value: appState.chosenMealId)
        .task(id: "\(attempt)-\(appState.pricesVersion)") {
            do {
                let meals = try await repository.all()
                // The meals fade in rather than cutting in over the empty page.
                withAnimation(Motion.settle) { phase = .loaded(meals) }
            } catch {
                phase = .failed
            }
        }
    }

    private func content(_ meals: [Meal]) -> some View {
        let filtered = filter(meals)
        let visible = showAll ? filtered : Array(filtered.prefix(initialVisible))
        let isFiltering = showSaved || (fromKitchen && !appState.pantry.isEmpty) || !activeTags.isEmpty || !query.trimmingCharacters(in: .whitespaces).isEmpty
        let sections = cravingSections(filtered)

        return ScrollView {
            // Lazy: only the craving rows on screen are built. Building all twelve (about 36 photo
            // cards) before the first frame left Browse blank for most of a second on first open.
            LazyVStack(alignment: .leading, spacing: Space.xl) {
                HStack {
                    Logo()
                    Spacer()
                    savedButton
                }
                .frame(minHeight: 44)

                searchField

                // Filters only show up while you're searching or filtering, so the food comes first.
                if isFiltering || searchFocused {
                    filterChips
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if isFiltering {
                    results(filtered: filtered, visible: visible)
                } else {
                    ForEach(sections) { section in
                        cravingRow(section)
                            .id(section.craving)
                    }
                    // Where every price on this page comes from, said once at the foot, so nothing
                    // sits between the cravings and the food.
                    PriceSourcesButton(summary: priceSourceLabel(meals: filtered)) {
                        priceSourceText(priceSourceLine(meals: filtered))
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                            .frame(minHeight: 44, alignment: .leading)
                    }
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
            .animation(Motion.settle, value: isFiltering)
            .animation(Motion.settle, value: searchFocused)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    // MARK: Craving rows

    private struct CravingSection: Identifiable {
        let craving: Craving
        /// Cheapest first: the meals that cost least lead each row.
        let meals: [Meal]
        var id: Craving { craving }
    }

    private func cravingSections(_ meals: [Meal]) -> [CravingSection] {
        Craving.allCases.compactMap { craving in
            let family = meals
                .filter { $0.craving == craving }
                .sorted { $0.priceCentsPerServing < $1.priceCentsPerServing }
            return family.isEmpty ? nil : CravingSection(craving: craving, meals: family)
        }
    }

    private func cravingRow(_ section: CravingSection) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(spacing: 8) {
                CravingArt(craving: section.craving, size: 30)
                Text(section.craving.label)
                    .font(MimiFont.serif(22, relativeTo: .title3))
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(section.meals) { meal in
                        mealCard(meal)
                            .frame(width: 168)
                            // Cards ease in from the row's edges as it scrolls; still with Reduce Motion.
                            .scrollTransition(.interactive, axis: .horizontal) { [still = reduceMotion] card, phase in
                                card
                                    .scaleEffect(still || phase.isIdentity ? 1 : 0.93)
                                    .opacity(still || phase.isIdentity ? 1 : 0.7)
                            }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, Space.xl)
            }
            .padding(.horizontal, -Space.xl)
            .scrollTargetBehavior(.viewAligned)
        }
    }

    // MARK: Search, filter and saved results

    @ViewBuilder
    private func results(filtered: [Meal], visible: [Meal]) -> some View {
        HStack {
            Text(showSaved ? "Saved" : "\(filtered.count) meal\(filtered.count == 1 ? "" : "s")")
                .mimiText(.heading)
                .foregroundStyle(Color.mimiInk)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if filtered.count > initialVisible {
                Button(showAll ? "Show less" : "See all") { showAll.toggle() }
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiAction)
                    .frame(minHeight: 44)
            }
        }

        if filtered.isEmpty {
            noMatches
        } else {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                alignment: .leading,
                spacing: Space.xl
            ) {
                ForEach(visible) { mealCard($0) }
            }
        }
    }

    private func mealCard(_ meal: Meal) -> some View {
        NavigationLink(value: MealRoute(mealId: meal.id)) {
            MealCardContent(meal: meal)
        }
        .buttonStyle(.plain)
        // The card reads name, price and protein; Voice Control only needs the name.
        .accessibilityInputLabels([meal.name])
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.mimiInkMuted)
                .accessibilityHidden(true)
            // The question is the search: one field instead of a title, a button and a field.
            TextField("What are you craving?", text: $query)
                .accessibilityLabel("Search meals")
                .accessibilityHint("Try a dish, an ingredient, Quick or High protein")
                .mimiText(.body)
                .foregroundStyle(Color.mimiInk)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.mimiInkMuted)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 52)
        .background(Color.mimiSurface, in: Capsule())
        .cardShadow()
    }

    /// Saved meals, one tap from the top: a heart that fills while you're looking at them.
    private var savedButton: some View {
        Button {
            withAnimation(Motion.settle) { showSaved.toggle() }
        } label: {
            MiIcon(showSaved ? .heartFill : .heart, size: 24)
                .foregroundStyle(Color.mimiInk)
                .frame(width: 44, height: 44)
                .overlay(alignment: .topTrailing) {
                    if !appState.savedMealIds.isEmpty && !showSaved {
                        Text("\(appState.savedMealIds.count)")
                            .font(MimiFont.sans(11, .semibold, relativeTo: .caption2))
                            .foregroundStyle(Color.mimiOnDark)
                            .padding(.horizontal, 5)
                            .frame(minWidth: 18, minHeight: 18)
                            .background(Color.mimiActionFill, in: Capsule())
                            .offset(x: 2, y: 2)
                    }
                }
                .pop(trigger: showSaved)
        }
        .buttonStyle(MimiPressStyle())
        .sensoryFeedback(.selection, trigger: showSaved)
        .accessibilityLabel(showSaved ? "Back to all meals" : "Saved meals, \(appState.savedMealIds.count)")
        .accessibilityInputLabels(showSaved ? ["All meals", "Back to all meals"] : ["Saved", "Saved meals"])
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.sm) {
                if !appState.pantry.isEmpty {
                    ChipButton(title: "From my kitchen", isSelected: fromKitchen) {
                        fromKitchen.toggle()
                    }
                }
                ForEach(MealTag.allCases, id: \.self) { tag in
                    ChipButton(title: tag.label, isSelected: activeTags.contains(tag)) {
                        if activeTags.contains(tag) {
                            activeTags.remove(tag)
                        } else {
                            activeTags.insert(tag)
                        }
                    }
                }
            }
        }
    }

    private var noMatches: some View {
        VStack(spacing: Space.md) {
            // The same drawings as the other empty screens: an empty recipe box before anything is
            // saved, a magnifier over an empty bowl when a search finds nothing.
            Image(showSaved && appState.savedMealIds.isEmpty ? "empty-saved" : "empty-search")
                .resizable()
                .scaledToFit()
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)
            Text(showSaved && appState.savedMealIds.isEmpty
                 ? "No saved meals yet. Tap the heart on a recipe you’d make again."
                 : "Nothing by that name yet. Try a dish, an ingredient, or fewer filters.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiInkMuted)
                .multilineTextAlignment(.center)
            if !activeTags.isEmpty {
                Button("Clear filters") { activeTags.removeAll() }
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiAction)
                    .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.xxxl)
    }

    private func filter(_ meals: [Meal]) -> [Meal] {
        // Loose matching: "tex mex" finds Tex-Mex, "high protein" finds the High protein tag.
        func norm(_ text: String) -> String { text.lowercased().replacingOccurrences(of: "-", with: " ") }
        let q = norm(query.trimmingCharacters(in: .whitespaces))
        let matches = meals.filter { meal in
            // Browse holds the same meals Mimi picks: allowed, and keeping the PickPromise.
            guard appState.effectivePreferences.allows(meal), PickPromise.holds(for: meal) else { return false }
            if showSaved && !appState.isSaved(meal.id) { return false }
            if fromKitchen && !appState.pantry.isEmpty {
                // At least half of the meal is already at home.
                let coverage = pantryCoverage(meal, appState.pantry)
                if coverage.have * 2 < coverage.total { return false }
            }
            let matchesQuery = q.isEmpty
                || norm(meal.name).contains(q)
                || norm(meal.description).contains(q)
                || norm(meal.craving.label).contains(q)
                || meal.tags.contains { norm($0.label).contains(q) }
                || meal.ingredients.contains { norm($0.name).contains(q) }
            return matchesQuery && activeTags.isSubset(of: meal.tags)
        }
        guard fromKitchen && !appState.pantry.isEmpty else { return matches }
        return matches.sorted { pantryCoverage($0, appState.pantry).have > pantryCoverage($1, appState.pantry).have }
    }
}
