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
    /// Off on the List tab, whose colored header already names the dinner.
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
        .toolbar(.hidden, for: .navigationBar)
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

        return ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                // The dinner this list is for, so it never feels like a generic checklist.
                if showsHeader {
                HStack(spacing: Space.md) {
                    MealPhotoView(meal: chosen, monogramSize: 24)
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Grocery list")
                            .mimiText(.title)
                            .foregroundStyle(Color.mimiInk)
                            .accessibilityAddTraits(.isHeader)
                        Text("For \(chosen.name.lowercased()) · \(servings) serving\(servings == 1 ? "" : "s")")
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                            .lineLimit(2)
                    }
                }
                }

                VStack(alignment: .leading, spacing: Space.sm) {
                    AdaptiveRow {
                        Text(originalTotal == nil ? "Estimated total" : "With Mimi’s pick")
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiInkMuted)
                    } trailing: {
                        Text(Format.money(list.totalCents))
                            .mimiText(.data)
                            .foregroundStyle(Color.mimiInk)
                            .contentTransition(.numericText(value: Double(list.totalCents)))
                            .animation(.snappy, value: list.totalCents)
                    }
                    if let originalTotal {
                        Divider().overlay(Color.mimiLine)
                        AdaptiveRow {
                            Text("Without the swap")
                                .mimiText(.bodySmall)
                                .foregroundStyle(Color.mimiInkMuted)
                        } trailing: {
                            Text(Format.money(originalTotal))
                                .mimiText(.label)
                                .strikethrough()
                                .foregroundStyle(Color.mimiInkMuted)
                        }
                    }
                    if let savings, savings > 0 {
                        Text("You’re saving \(Format.money(savings)) today")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiSavings)
                            .contentTransition(.numericText(value: Double(savings)))
                            .animation(.snappy, value: savings)
                    }
                    if !split.atHome.isEmpty {
                        Divider().overlay(Color.mimiLine)
                        AdaptiveRow {
                            Text("To buy today")
                                .mimiText(.label)
                                .foregroundStyle(Color.mimiInk)
                        } trailing: {
                            Text(Format.money(split.toBuyCents))
                                .mimiText(.data)
                                .foregroundStyle(Color.mimiAction)
                                .contentTransition(.numericText(value: Double(split.toBuyCents)))
                                .animation(.snappy, value: split.toBuyCents)
                        }
                        Text("\(Format.money(split.atHomeCents)) of it is already at home")
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                    }
                    RegisterEstimate(rows: split.toBuy)
                }
                .padding(Space.lg)
                .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
                .accessibilityElement(children: .combine)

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
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiInk)
                            .padding(.horizontal, Space.lg)
                            .frame(minHeight: 44)
                            .background(Color.mimiSurface, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.mimiLine))
                    }
                }

                if itemsLeft == 0 && !split.toBuy.isEmpty {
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
                    .transition(.opacity)
                }

                // One setup nudge at a time: where you shop first (it changes every price), then the pantry.
                if appState.priceRegion == nil {
                    RegionPrompt { showRegion = true }
                } else if appState.pantry.isEmpty {
                    PantryPrompt { showPantry = true }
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

                LeftoverSection(
                    dinners: dinnersForLeftovers(
                        split.toBuy, among: appState.meals, servings: servings,
                        excluding: Set([chosen.id, original?.id].compactMap { $0 })
                    ),
                    leftoverCents: checkout(split.toBuy).leftoverCents,
                    onAdd: { meal in
                        // Both dinners go on one week list, so the packs are shared and the register total drops.
                        appState.addToWeek(chosen.id, replacing: original?.id ?? chosen.id)
                        appState.addToWeek(meal.id, replacing: meal.id)
                    },
                    onSeeWeek: { withAnimation(.snappy) { appState.listMode = .week } }
                )
                .id("leftovers")

                VStack(alignment: .leading, spacing: Space.xs) {
                    SourceLabel(text: chosen.priceSource)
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
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
            // The stamp lands with a little bounce when the last item is checked.
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .snappy, value: itemsLeft == 0)
        }
        #if DEBUG
        // Screenshot hook (debug builds only): -mimiScroll leftovers.
        .task {
            if UserDefaults.standard.string(forKey: "mimiScroll") == "leftovers" {
                try? await Task.sleep(for: .milliseconds(600))
                proxy.scrollTo("leftovers", anchor: .center)
            }
        }
        #endif
        }
        .sensoryFeedback(.success, trigger: itemsLeft) { old, new in old > 0 && new == 0 }
        .onChange(of: itemsLeft) { old, new in
            if old > 0 && new == 0 { SoundEffects.shared.play(.stamp) }
        }
    }

    private func toggle(_ rowId: String) {
        SoundEffects.shared.play(.tick)
        withAnimation(.snappy) { appState.toggleChecked(rowId) }
    }

    private func aisleSection(_ group: AisleGroup) -> some View {
        let left = group.rows.filter { !appState.checkedRowIds.contains($0.id) }.count

        return VStack(spacing: 0) {
            AdaptiveRow {
                Text(group.aisle.rawValue)
                    .mimiText(.eyebrow)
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
            .padding(.top, Space.md)
            .padding(.bottom, Space.xs)

            let ordered = group.rows.filter { !appState.checkedRowIds.contains($0.id) }
                + group.rows.filter { appState.checkedRowIds.contains($0.id) }
            ForEach(Array(ordered.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Color.mimiLine) }
                SwipeToCheck(
                    isChecked: appState.checkedRowIds.contains(row.id),
                    onToggle: { toggle(row.id) },
                    onHome: { withAnimation(.snappy) { appState.toggleHave(row.id) } }
                ) {
                    GroceryRowView(
                        row: row,
                        isChecked: appState.checkedRowIds.contains(row.id),
                        onToggle: { toggle(row.id) }
                    )
                }
                .contextMenu {
                    if let item = priceable.first(where: { $0.id == UserPrices.key(row.name) }) {
                        Button { editing = item } label: { Label("Edit price", image: MimiIcon.tag.rawValue) }
                    }
                }
            }
        }
        .padding(.horizontal, Space.lg)
        .padding(.bottom, Space.xs)
        .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
    }
}
