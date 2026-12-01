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
    @FocusState private var searchFocused: Bool

    private let initialVisible = 6

    var body: some View {
        Group {
            switch phase {
            case .loading:
                LoadingStateView(label: "Finding tonight's meals…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(let meals):
                content(meals)
            }
        }
        .mimiScreen()
        .toolbar(.hidden, for: .navigationBar)
        .task(id: "\(attempt)-\(appState.pricesVersion)") {
            phase = .loading
            do {
                phase = .loaded(try await repository.all())
            } catch {
                phase = .failed
            }
        }
    }

    private func content(_ meals: [Meal]) -> some View {
        let prefs = appState.effectivePreferences
        let featured = meals.first { $0.id == Fixtures.featuredMealId && prefs.allows($0) }
        let filtered = filter(meals, excluding: featured?.id)
        let visible = showAll ? filtered : Array(filtered.prefix(initialVisible))
        let isFiltering = !activeTags.isEmpty || !query.trimmingCharacters(in: .whitespaces).isEmpty

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                HStack {
                    Logo()
                    Spacer()
                    Button {
                        searchFocused = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(Color.mimiInk)
                            .frame(width: 44, height: 44)
                            .background(Color.mimiSurface, in: Circle())
                            .overlay(Circle().strokeBorder(Color.mimiLine))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Search")
                }

                Text("What sounds good tonight?")
                    .mimiText(.display)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)

                searchField

                if let featured {
                    NavigationLink(value: MealRoute(mealId: featured.id)) {
                        FeaturedMealCard(meal: featured)
                    }
                    .buttonStyle(.plain)
                }

                filterChips

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("For tonight")
                            .mimiText(.heading)
                            .foregroundStyle(Color.mimiInk)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        if filtered.count > initialVisible {
                            Button(showAll ? "Show less" : "See all") { showAll.toggle() }
                                .mimiText(.label)
                                .foregroundStyle(Color.mimiAccent)
                                .frame(minHeight: 44)
                        }
                    }
                    if isFiltering && !filtered.isEmpty {
                        HStack(spacing: Space.sm) {
                            Text("\(filtered.count) meal\(filtered.count == 1 ? "" : "s") match")
                                .mimiText(.bodySmall)
                                .foregroundStyle(Color.mimiInkMuted)
                            if !activeTags.isEmpty {
                                Button("Clear filters") { activeTags.removeAll() }
                                    .font(.custom("Inter-SemiBold", size: 13, relativeTo: .footnote))
                                    .foregroundStyle(Color.mimiAccent)
                                    .frame(minHeight: 44)
                            }
                        }
                    }
                }

                if filtered.isEmpty {
                    noMatches
                } else {
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
                        alignment: .leading,
                        spacing: Space.xl
                    ) {
                        ForEach(visible) { meal in
                            NavigationLink(value: MealRoute(mealId: meal.id)) {
                                MealCardContent(meal: meal)
                            }
                            .buttonStyle(.plain)
                            .overlay(alignment: .topTrailing) {
                                SaveHeartButton(mealName: meal.name, isSaved: appState.isSaved(meal.id)) {
                                    appState.toggleSaved(meal.id)
                                }
                                .padding(2)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.mimiInkMuted)
                .accessibilityHidden(true)
            TextField("Search meals, ingredients or needs", text: $query)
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

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.sm) {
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
            Text("Nothing matches yet. Try another search or fewer filters.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiInkMuted)
                .multilineTextAlignment(.center)
            if !activeTags.isEmpty {
                Button("Clear filters") { activeTags.removeAll() }
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiAccent)
                    .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.xxxl)
    }

    private func filter(_ meals: [Meal], excluding featuredId: String?) -> [Meal] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return meals.filter { meal in
            guard meal.id != featuredId, appState.effectivePreferences.allows(meal) else { return false }
            let matchesQuery = q.isEmpty
                || meal.name.lowercased().contains(q)
                || meal.description.lowercased().contains(q)
                || meal.ingredients.contains { $0.name.lowercased().contains(q) }
            return matchesQuery && activeTags.isSubset(of: meal.tags)
        }
    }
}

/// The large "Tonight's pick" card with a gradient scrim over the photo.
private struct FeaturedMealCard: View {
    let meal: Meal

    var body: some View {
        MealPhotoView(meal: meal, monogramSize: 64)
            .frame(height: 200)
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.38),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.88), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .topLeading) {
                Label {
                    Text("Tonight's pick").mimiText(.eyebrow)
                } icon: {
                    Image(systemName: "sparkle").font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(Color.mimiAccent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.mimiSurface, in: Capsule())
                .padding(.top, Space.lg)
                .padding(.leading, 18)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(meal.name).mimiText(.heading)
                    Text("\(Format.number(meal.proteinG))g protein · \(meal.timeMinutes) min · \(Format.money(meal.priceCentsPerServing))")
                        .mimiText(.bodySmall)
                        .opacity(0.9)
                }
                .foregroundStyle(Color.mimiOnDark)
                .padding(18)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .cardShadow()
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Tonight's pick: \(meal.name), \(Format.number(meal.proteinG)) grams protein, \(meal.timeMinutes) minutes, \(Format.money(meal.priceCentsPerServing))")
    }
}
