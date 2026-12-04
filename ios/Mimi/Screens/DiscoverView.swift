import SwiftUI
import MimiCore

struct DiscoverView: View {
    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState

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
        .animation(.snappy, value: appState.chosenMealId)
        .task(id: "\(attempt)-\(appState.pricesVersion)") {
            do {
                phase = .loaded(try await repository.all())
            } catch {
                phase = .failed
            }
        }
    }

    private func content(_ meals: [Meal]) -> some View {
        let filtered = filter(meals)
        let visible = showAll ? filtered : Array(filtered.prefix(initialVisible))
        let isFiltering = showSaved || (fromKitchen && !appState.pantry.isEmpty) || !activeTags.isEmpty || !query.trimmingCharacters(in: .whitespaces).isEmpty
        let prefs = appState.effectivePreferences
        let allowed = prefs.filter(meals)
        // Meals that are some other meal's cheaper swap get a "Smart pick" badge.
        let smartPicks = Set(allowed.compactMap { rankSwaps(for: $0, among: allowed, goal: prefs.goal, pantry: appState.pantry)?.id })
        let sections = cravingSections(filtered)

        return ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                HStack {
                    Logo()
                    Spacer()
                    savedButton
                }
                .frame(minHeight: 44)

                searchField

                if !isFiltering {
                    cravingShortcuts(sections) { craving in
                        withAnimation(.snappy) { proxy.scrollTo(craving, anchor: .top) }
                    }
                }

                // Filters only show up while you're searching or filtering, so the food comes first.
                if isFiltering || searchFocused {
                    filterChips
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if isFiltering {
                    results(filtered: filtered, visible: visible, smartPicks: smartPicks)
                } else {
                    ForEach(sections) { section in
                        cravingRow(section, smartPicks: smartPicks)
                            .id(section.craving)
                    }
                    // Where every price on this page comes from, said once at the foot (each row
                    // carries it short), so nothing sits between the cravings and the food.
                    Text("Prices are estimates: \(compactPriceSourceLabel(filtered)).")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
            .animation(.snappy, value: isFiltering)
            .animation(.snappy, value: searchFocused)
        }
        .scrollDismissesKeyboard(.immediately)
        }
    }

    /// The craving stickers: one drawing per craving on a tinted tile; tapping jumps to its row.
    private func cravingShortcuts(_ sections: [CravingSection], jump: @escaping (Craving) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: Space.md) {
                ForEach(Array(sections.enumerated()), id: \.element.id) { index, section in
                    Button {
                        jump(section.craving)
                    } label: {
                        VStack(spacing: 6) {
                            CravingSticker(craving: section.craving, fallback: section.meals.last ?? section.meals[0], index: index)
                            Text(section.craving.label)
                                .font(.custom("BricolageGrotesque-SemiBold", size: 12, relativeTo: .caption))
                                .foregroundStyle(Color.mimiInk)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .frame(width: 78)
                                // A fixed 78-pt column under each sticker; the section headers below
                                // repeat these names at full size.
                                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        }
                    }
                    .buttonStyle(MimiPressStyle())
                    .accessibilityLabel("Jump to \(section.craving.label)")
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, 4)
        }
        .padding(.horizontal, -Space.xl)
    }

    // MARK: Craving rows

    private struct CravingSection: Identifiable {
        let craving: Craving
        /// Priciest first, so the row reads as a ladder down to the smartest version.
        let meals: [Meal]
        var id: Craving { craving }
    }

    private func cravingSections(_ meals: [Meal]) -> [CravingSection] {
        Craving.allCases.compactMap { craving in
            let family = meals
                .filter { $0.craving == craving }
                .sorted { $0.priceCentsPerServing > $1.priceCentsPerServing }
            return family.isEmpty ? nil : CravingSection(craving: craving, meals: family)
        }
    }

    private func cravingRow(_ section: CravingSection, smartPicks: Set<String>) -> some View {
        let high = Format.money(section.meals.first?.priceCentsPerServing ?? 0)
        let low = Format.money(section.meals.last?.priceCentsPerServing ?? 0)

        return VStack(alignment: .leading, spacing: Space.sm) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    CravingArt(craving: section.craving, size: 30)
                    Text(section.craving.label)
                        .font(.custom(MimiFont.chunky, size: 22, relativeTo: .title3))
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                }
                // The price range in plain words, with where the prices come from and when.
                Text("\(low) to \(high) a serving · \(shortPriceSourceLabel(section.meals))")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(section.meals) { meal in
                        mealCard(meal, smartPick: smartPicks.contains(meal.id))
                            .frame(width: 168)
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
    private func results(filtered: [Meal], visible: [Meal], smartPicks: Set<String>) -> some View {
        HStack {
            Text(showSaved ? "Saved" : "\(filtered.count) dinner\(filtered.count == 1 ? "" : "s")")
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
                ForEach(visible) { mealCard($0, smartPick: smartPicks.contains($0.id)) }
            }
        }
    }

    /// "4/6" when the person has a pantry and some of the meal is already at home.
    private func atHomeBadge(_ meal: Meal) -> String? {
        guard !appState.pantry.isEmpty else { return nil }
        let coverage = pantryCoverage(meal, appState.pantry)
        return coverage.have > 0 ? "\(coverage.have)/\(coverage.total)" : nil
    }

    private func mealCard(_ meal: Meal, smartPick: Bool = false) -> some View {
        NavigationLink(value: MealRoute(mealId: meal.id)) {
            MealCardContent(meal: meal, badge: smartPick ? "SMART PICK" : nil, atHome: atHomeBadge(meal))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            SaveHeartButton(mealName: meal.name, isSaved: appState.isSaved(meal.id)) {
                appState.toggleSaved(meal.id)
            }
            .padding(2)
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.mimiInkMuted)
                .accessibilityHidden(true)
            // The question is the search: one field instead of a title, a button and a field.
            TextField("What are you craving?", text: $query)
                .accessibilityLabel("Search dinners")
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
            withAnimation(.snappy) { showSaved.toggle() }
        } label: {
            MiIcon(showSaved ? .heartFill : .heart, size: 24)
                .foregroundStyle(showSaved ? Color.mimiAction : Color.mimiInk)
                .frame(width: 44, height: 44)
                .overlay(alignment: .topTrailing) {
                    if !appState.savedMealIds.isEmpty && !showSaved {
                        Text("\(appState.savedMealIds.count)")
                            .font(.custom("BricolageGrotesque-SemiBold", size: 11, relativeTo: .caption2))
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
        .accessibilityLabel(showSaved ? "Back to all dinners" : "Saved dinners, \(appState.savedMealIds.count)")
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
            Text(showSaved && appState.savedMealIds.isEmpty
                 ? "No saved dinners yet. Tap the heart on one you’d make again."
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
            guard appState.effectivePreferences.allows(meal) else { return false }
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

// MARK: Craving drawings

/// Mimi's drawing for a craving (a taco for Tex-Mex, a pot of chili...), or nothing if there isn't one.
struct CravingArt: View {
    let craving: Craving
    var size: CGFloat = 64

    static func has(_ craving: Craving) -> Bool { UIImage(named: "craving-\(craving.rawValue)") != nil }

    var body: some View {
        if Self.has(craving) {
            Image("craving-\(craving.rawValue)")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}

/// A craving drawn as a sticker on a tinted tile, slightly tilted like it was stuck on by hand.
/// Stickers drop in one after another the first time the row shows.
private struct CravingSticker: View {
    let craving: Craving
    let fallback: Meal
    let index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let tints: [Color] = [
        Color(light: 0xFBE1DA, dark: 0x3A201A), // tomato
        Color(light: 0xFDEBC4, dark: 0x3A2D14), // yolk
        Color(light: 0xE6F2E4, dark: 0x1E2E21), // basil
    ]

    private var tilt: Double { index.isMultiple(of: 2) ? -3 : 3 }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Self.tints[index % Self.tints.count])
                .frame(width: 70, height: 70)
                .rotationEffect(.degrees(tilt))
            if CravingArt.has(craving) {
                CravingArt(craving: craving, size: 66)
                    .offset(y: -2)
            } else {
                MealPhotoView(meal: fallback, monogramSize: 22)
                    .frame(width: 58, height: 58)
                    .clipShape(Circle())
            }
        }
        .frame(width: 78, height: 74)
        .scaleEffect(shown || reduceMotion ? 1 : 0.6)
        .opacity(shown || reduceMotion ? 1 : 0)
        .onAppear {
            guard !shown else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62).delay(Double(min(index, 6)) * 0.05)) {
                shown = true
            }
        }
    }
}
