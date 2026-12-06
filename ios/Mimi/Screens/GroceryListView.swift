import SwiftUI
import MimiCore

struct GroceryListView: View {
    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var phase: LoadPhase<(chosen: Meal, original: Meal?)?> = .loading
    @State private var attempt = 0
    @State private var showPrices = false
    @State private var editing: PriceableIngredient?
    @State private var cookingMeal: Meal?
    @State private var showPantry = false
    @State private var showRegion = false

    private var priceable: [PriceableIngredient] { priceableIngredients(applyingRegion(Fixtures.meals, appState.priceRegion)) }
    /// The dinner's photo and name at the top, for the sheet. Off on the List tab, whose title and
    /// first line already say what the list is for.
    var showsHeader = true

    /// Tonight's list is only ever for a meal the person picked, never one they just browsed.
    private var activeMealId: String? { appState.chosenMealId }

    var body: some View {
        Group {
            switch phase {
            case .loading:
                LoadingStateView(label: "Writing your list…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(nil):
                EmptyStateView(
                    title: "No list yet",
                    message: "Swap today’s dinner and its groceries land here, sorted by aisle.",
                    actionTitle: "See today’s swap",
                    action: {
                        appState.showList = false
                        appState.selectedTab = .tonight
                    },
                    art: "empty-list"
                )
            case .loaded(let loaded?):
                content(chosen: loaded.chosen, original: loaded.original)
            }
        }
        .mimiScreen()
        // On the List tab: a large title that tucks into the bar as you scroll. In the sheet that
        // opens after a swap: an inline title and Done.
        .navigationTitle(showsHeader ? "Grocery list" : "Today’s list")
        .navigationBarTitleDisplayMode(showsHeader ? .inline : .large)
        .toolbar {
            if showsHeader {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { appState.showList = false }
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
        .task(id: "\(activeMealId ?? "none")-\(appState.currentMealId ?? "none")-\(attempt)-\(appState.pricesVersion)") {
            guard let activeMealId else {
                phase = .loaded(nil)
                return
            }
            do {
                guard let chosen = try await repository.meal(id: activeMealId) else {
                    phase = .loaded(nil)
                    return
                }
                var original: Meal?
                if let currentId = appState.currentMealId, currentId != chosen.id {
                    original = try await repository.meal(id: currentId)
                }
                phase = .loaded((chosen: chosen, original: original))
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

    private func content(chosen: Meal, original: Meal?) -> some View {
        let servings = appState.servings
        let list = buildList([chosen], servings: servings)
        // What's already at home (marked for tonight, or always in the pantry) comes off the list.
        let split = splitList(list, haveRowIds: appState.haveRowIds, pantry: appState.pantry)
        // Compare totals built the same way, so both are sums of real rows.
        let originalTotal = original.map { buildList([$0], servings: servings).totalCents }
        let savings = originalTotal.map { $0 - list.totalCents }
        let itemsLeft = split.toBuy.filter { !appState.checkedRowIds.contains($0.id) }.count
        // A system list, so the swipes, separators and VoiceOver actions are the ones iPhone
        // users already know from Mail and Reminders.
        return List {
            // The dinner this list is for, so it never feels like a generic checklist.
            if showsHeader {
                HStack(spacing: Space.md) {
                    MealPhotoView(meal: chosen, monogramSize: 24)
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(chosen.name)
                            .mimiText(.heading)
                            .foregroundStyle(Color.mimiInk)
                            .lineLimit(2)
                        Text("\(servings) serving\(servings == 1 ? "" : "s")")
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                    }
                }
                .accessibilityElement(children: .combine)
                .plainRow()
            } else {
                Text("For \(chosen.name.lowercased()) · \(servings) serving\(servings == 1 ? "" : "s")")
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInkMuted)
                    .plainRow(top: 0)
            }

            ListTotalsCard(
                toBuy: split.toBuy,
                savedCents: savings,
                savedAgainst: original.map { "the \($0.name.lowercased())" } ?? ""
            )
            .plainRow()

            // One status: the count, with its bar right under it.
            AdaptiveRow {
                VStack(alignment: .leading, spacing: Space.sm) {
                    Text(itemsLeft == 0 ? "All bought. Enjoy dinner." : "\(itemsLeft) of \(split.toBuy.count) items left")
                        .mimiText(.label)
                        .foregroundStyle(itemsLeft == 0 ? Color.mimiAccent : Color.mimiInk)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: itemsLeft)
                    ProgressView(value: Double(split.toBuy.count - itemsLeft), total: Double(max(split.toBuy.count, 1)))
                        .tint(Color.mimiAccent)
                        .animation(.snappy, value: itemsLeft)
                        .accessibilityHidden(true)
                }
            } trailing: {
                ShareLink(
                    item: listShareText(meal: chosen, servings: servings, list: GroceryList(rows: split.toBuy, totalCents: split.toBuyCents)),
                    subject: Text("Mimi list: \(chosen.name)")
                ) {
                    Label("Share list", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .plainRow()

            if itemsLeft == 0 && !split.toBuy.isEmpty {
                VStack(spacing: Space.lg) {
                    DoneStamp(savedCents: savings)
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
                    .buttonStyle(PrimaryButtonStyle(icon: .asset(MimiIcon.cookFill.rawValue)))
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
                withAnimation(.snappy) {
                    if appState.haveRowIds.contains(row.id) {
                        appState.toggleHave(row.id)
                    } else {
                        appState.pantry.set(row.name, false)
                    }
                }
            }
            .plainRow()

            VStack(alignment: .leading, spacing: Space.xs) {
                AllergenNote()
                Button {
                    showPrices = true
                } label: {
                    Label { Text("Prices off? Enter what you pay") } icon: { MiIcon(.tag, size: 16, relativeTo: .subheadline) }
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiAction)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            .plainRow(bottom: Space.xxl)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        // The stamp lands with a little bounce when the last item is checked.
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .snappy, value: itemsLeft == 0)
        .sensoryFeedback(.success, trigger: itemsLeft) { old, new in old > 0 && new == 0 }
        .onChange(of: itemsLeft) { old, new in
            if old > 0 && new == 0 { SoundEffects.shared.play(.stamp) }
        }
    }

    private func toggle(_ rowId: String) {
        SoundEffects.shared.play(.tick)
        withAnimation(.snappy) { appState.toggleChecked(rowId) }
    }

    @ViewBuilder
    private func aisleSection(_ group: AisleGroup) -> some View {
        let left = group.rows.filter { !appState.checkedRowIds.contains($0.id) }.count
        let ordered = group.rows.filter { !appState.checkedRowIds.contains($0.id) }
            + group.rows.filter { appState.checkedRowIds.contains($0.id) }

        Section {
            AdaptiveRow {
                Text(group.aisle.rawValue)
                    .mimiText(.heading)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
            } trailing: {
                // The overall count lives at the top; an aisle only speaks up when it's finished.
                if left == 0 {
                    Label("Done", systemImage: "checkmark")
                        .mimiText(.eyebrow)
                        .foregroundStyle(Color.mimiAccent)
                        .transition(.scale.combined(with: .opacity))
                }
            }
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
                        Button { withAnimation(.snappy) { appState.toggleHave(row.id) } } label: {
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

            // Where every price in this aisle comes from, and when.
            Text(rowsSourceLabel(group.rows))
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
                .fixedSize(horizontal: false, vertical: true)
                .plainRow(top: Space.xs, bottom: Space.sm)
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
