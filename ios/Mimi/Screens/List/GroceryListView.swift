import SwiftUI
import MimiCore

struct GroceryListView: View {
    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Ticked rows sink to the bottom of their aisle a beat after the tick lands, so the tick is
    /// seen in place and quick ticks settle together. Nil until the list first appears.
    @State private var sunkRowIds: Set<String>?

    @State private var phase: LoadPhase<Meal?> = .loading
    @State private var attempt = 0
    @State private var showPrices = false
    @State private var editing: PriceableIngredient?
    @State private var cookingMeal: Meal?
    @State private var showPantry = false
    @State private var showRegion = false

    private var priceable: [PriceableIngredient] { priceableIngredients(applyingRegion(Fixtures.meals, appState.priceRegion)) }
    /// True in the sheet that opens after Make my list (inline title and Done); false on the List tab.
    var showsHeader = true

    /// Tonight's list is only ever for a meal the person picked, never one they just browsed.
    private var activeMealId: String? { appState.chosenMealId }

    /// The meal is already in memory, so the list shows on the sheet's first frame instead of a
    /// loading page; the repository's answer then lands in the same branch, so nothing re-mounts
    /// (and the total's count-up isn't cut short).
    private var shown: LoadPhase<Meal?> {
        if case .loading = phase, let activeMealId,
           let local = appState.meals.first(where: { $0.id == activeMealId }) {
            return .loaded(local)
        }
        return phase
    }

    var body: some View {
        Group {
            switch shown {
            case .loading:
                LoadingStateView(label: "Writing your list…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(nil):
                EmptyStateView(
                    title: "No list yet",
                    message: "Pick today’s meal and its groceries land here, sorted by aisle.",
                    actionTitle: "See today’s pick",
                    action: { router.show(.pick) },
                    art: "empty-list"
                )
            case .loaded(let chosen?):
                content(chosen: chosen)
            }
        }
        .mimiScreen()
        // On the List tab: a large title that tucks into the bar as you scroll. In the sheet that
        // opens after Make my list: an inline title and Done.
        .navigationTitle("Your list")
        .navigationBarTitleDisplayMode(showsHeader ? .inline : .large)
        .toolbar {
            if showsHeader {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: router.dismissSheet)
                }
            }
        }
        // In the store, the list shouldn't lock the phone.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .sheet(isPresented: $showPrices) {
            NavigationStack { YourPricesView() }
        }
        .sheet(item: $editing) { PriceEditorSheet(item: $0) }
        .fullScreenCover(item: $cookingMeal) { CookModeView(meal: $0, servings: appState.servings) }
        .sheet(isPresented: $showPantry) {
            NavigationStack { PantryView() }
        }
        .sheet(isPresented: $showRegion) {
            NavigationStack { RegionView() }
        }
        .task(id: "\(activeMealId ?? "none")-\(attempt)-\(appState.pricesVersion)") {
            guard let activeMealId else {
                phase = .loaded(nil)
                return
            }
            do {
                guard let chosen = try await repository.meal(id: activeMealId) else {
                    phase = .loaded(nil)
                    return
                }
                phase = .loaded(chosen)
                #if DEBUG
                // Screenshot hooks (debug builds only): -mimiCheck <n> checks the first n rows to buy,
                // -mimiPrices YES opens Your prices.
                let checks = UserDefaults.standard.integer(forKey: "mimiCheck")
                if checks > 0, appState.checkedRowIds.isEmpty {
                    let split = splitList(buildList([chosen], servings: appState.servings), haveRowIds: appState.haveRowIds, pantry: appState.pantry)
                    appState.checkedRowIds = Set(split.toBuy.prefix(checks).map(\.id))
                }
                if UserDefaults.standard.bool(forKey: "mimiPrices") { showPrices = true }
                #endif
            } catch {
                phase = .failed
            }
        }
    }

    private func content(chosen: Meal) -> some View {
        let servings = appState.servings
        let list = buildList([chosen], servings: servings)
        // What's already at home (marked for tonight, or always in the pantry) comes off the list.
        let split = splitList(list, haveRowIds: appState.haveRowIds, pantry: appState.pantry)
        let itemsLeft = split.toBuy.filter { !appState.checkedRowIds.contains($0.id) }.count
        // A system list, so the swipes, separators and VoiceOver actions are the ones iPhone
        // users already know from Mail and Reminders.
        return List {
            // Three things above the items: what it's for, what it comes to, how far along you are.
            Text("\(chosen.name) · \(servings) serving\(servings == 1 ? "" : "s")")
                .mimiText(.body)
                .foregroundStyle(Color.mimiInkMuted)
                .plainRow(top: 0)

            // Only the sheet that opens after Make my list plays the arrival, never the List tab.
            ListTotalsCard(
                toBuy: split.toBuy,
                arriving: showsHeader && router.listJustMade,
                onArrived: { router.listJustMade = false }
            )
                .plainRow()

            ProgressView(value: Double(split.toBuy.count - itemsLeft), total: Double(max(split.toBuy.count, 1)))
                .tint(Color.mimiInk)
                .animation(Motion.settle, value: itemsLeft)
                .accessibilityLabel("Items left")
                .accessibilityValue(itemsLeft == 0 ? "All bought" : "\(itemsLeft) of \(split.toBuy.count)")
                .plainRow(bottom: Space.md)

            if itemsLeft == 0 && !split.toBuy.isEmpty {
                VStack(spacing: Space.lg) {
                    DoneStamp()
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .scale(scale: 1.8).combined(with: .opacity)
                        )
                    // Shopping's done: the next step is the stove.
                    Button {
                        cookingMeal = chosen
                    } label: {
                        Text("Start cooking")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .plainRow()
                .transition(.opacity)
            }

            // One setup nudge at a time: where you shop first (it changes every price), then the pantry.
            if appState.priceRegion == nil {
                RegionPrompt { showRegion = true }.plainRow()
            } else if appState.pantry.isEmpty {
                PantryPrompt { showPantry = true }.plainRow()
            }

            ForEach(groupByAisle(split.toBuy)) { group in
                aisleSection(group)
            }

            AtHomeSection(rows: split.atHome, marked: appState.haveRowIds) { row in
                withAnimation(Motion.settle) {
                    if appState.haveRowIds.contains(row.id) {
                        appState.toggleHave(row.id)
                    } else {
                        appState.pantry.set(row.name, false)
                    }
                }
            }
            .plainRow()

            VStack(alignment: .leading, spacing: Space.xs) {
                // Where every price on the list comes from, said once in plain words.
                PriceSourcesButton(summary: priceSourceLabel(meals: [chosen])) {
                    priceSourceText(priceSourceLine(rows: split.toBuy + split.atHome))
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 44, alignment: .leading)
                }
                AllergenNote()
                Button {
                    showPrices = true
                } label: {
                    Label { Text("Prices off? Enter what you pay") } icon: { MiIcon(.tag, size: 16, relativeTo: .subheadline) }
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiInk)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            .plainRow(bottom: Space.xxl)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(
                    item: listShareText(meal: chosen, servings: servings, list: GroceryList(rows: split.toBuy, totalCents: split.toBuyCents)),
                    subject: Text("Mimi list: \(chosen.name)")
                ) {
                    Label("Share list", systemImage: "square.and.arrow.up")
                }
            }
        }
        .environment(\.defaultMinListRowHeight, 0)
        // The stamp lands with a little bounce when the last item is checked.
        .animation(Motion.celebrate, value: itemsLeft == 0)
        .sensoryFeedback(.success, trigger: itemsLeft) { old, new in old > 0 && new == 0 }
        .onChange(of: itemsLeft) { old, new in
            if old > 0 && new == 0 { SoundEffects.shared.play(.stamp) }
        }
        .task(id: appState.checkedRowIds) {
            if sunkRowIds != nil && !reduceMotion { try? await Task.sleep(for: .milliseconds(450)) }
            guard !Task.isCancelled else { return }
            withAnimation(Motion.settle) { sunkRowIds = appState.checkedRowIds }
        }
    }

    private func toggle(_ rowId: String) {
        SoundEffects.shared.play(.tick)
        withAnimation(Motion.settle) { appState.toggleChecked(rowId) }
    }

    @ViewBuilder
    private func aisleSection(_ group: AisleGroup) -> some View {
        let left = group.rows.filter { !appState.checkedRowIds.contains($0.id) }.count
        let sunk = sunkRowIds ?? appState.checkedRowIds
        let ordered = group.rows.filter { !sunk.contains($0.id) } + group.rows.filter { sunk.contains($0.id) }

        Section {
            Text(group.aisle.rawValue)
                .mimiText(.heading)
                .foregroundStyle(left == 0 ? Color.mimiInkMuted : Color.mimiInk)
                .accessibilityAddTraits(.isHeader)
                .animation(Motion.settle, value: left)
                .plainRow(top: Space.lg, bottom: Space.xs)

            ForEach(Array(ordered.enumerated()), id: \.element.id) { index, row in
                let checked = appState.checkedRowIds.contains(row.id)
                GroceryRowView(row: row, isChecked: checked, onToggle: { toggle(row.id) })
                    // Swipe right: got it. Swipe left: already at home.
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button { toggle(row.id) } label: {
                            Label(checked ? "Undo" : "Got it", systemImage: checked ? "arrow.uturn.backward" : "checkmark")
                        }
                        .tint(checked ? Color.mimiInkMuted : Color.mimiAccentFill)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button { withAnimation(Motion.settle) { appState.toggleHave(row.id) } } label: {
                            Label("At home", image: MimiIcon.pantryFill.rawValue)
                        }
                        .tint(Color.mimiSurfaceInverse)
                    }
                    .contextMenu {
                        if let item = priceable.first(where: { $0.id == UserPrices.key(row.name) }) {
                            Button { editing = item } label: { Label("Edit price", image: MimiIcon.tag.rawValue) }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: Space.xl, bottom: 0, trailing: Space.xl))
                    .listRowBackground(Color.mimiBg)
                    .listRowSeparatorTint(Color.mimiLine)
                    // Lines between items only: none above the first or below the last.
                    .listRowSeparator(.hidden, edges: hiddenEdges(index, of: ordered.count))
            }
        }
    }
}

private func hiddenEdges(_ index: Int, of count: Int) -> VerticalEdge.Set {
    var edges: VerticalEdge.Set = []
    if index == 0 { edges.insert(.top) }
    if index == count - 1 { edges.insert(.bottom) }
    return edges
}

private extension View {
    /// A list row that isn't a list item: page background, no separators, the page's margins.
    func plainRow(top: CGFloat = Space.sm, bottom: CGFloat = Space.sm) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .listRowInsets(EdgeInsets(top: top, leading: Space.xl, bottom: bottom, trailing: Space.xl))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
