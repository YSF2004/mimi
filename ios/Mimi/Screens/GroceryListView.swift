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

    private let priceable = priceableIngredients(Fixtures.meals)

    private var activeMealId: String? { appState.chosenMealId ?? appState.currentMealId }

    var body: some View {
        Group {
            switch phase {
            case .loading:
                LoadingStateView(label: "Building your list…")
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(nil):
                EmptyStateView(
                    title: "No list yet",
                    message: "Pick a meal and compare it to build tonight's grocery list.",
                    actionTitle: "Browse meals",
                    action: {
                        appState.showList = false
                        appState.selectedTab = .browse
                    }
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
            } catch {
                phase = .failed
            }
        }
    }

    private func content(chosen: Meal, original: Meal?) -> some View {
        let servings = appState.servings
        let list = buildList([chosen], servings: servings)
        // Compare totals built the same way, so both are sums of real rows.
        let originalTotal = original.map { buildList([$0], servings: servings).totalCents }
        let savings = originalTotal.map { $0 - list.totalCents }
        let itemsLeft = list.rows.filter { !appState.checkedRowIds.contains($0.id) }.count

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                // The dinner this list is for, so it never feels like a generic checklist.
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

                VStack(alignment: .leading, spacing: Space.sm) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(originalTotal == nil ? "Estimated total" : "With Mimi's pick")
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiInkMuted)
                        Spacer()
                        Text(Format.money(list.totalCents))
                            .mimiText(.data)
                            .foregroundStyle(Color.mimiInk)
                            .contentTransition(.numericText(value: Double(list.totalCents)))
                            .animation(.snappy, value: list.totalCents)
                    }
                    if let originalTotal {
                        Divider().overlay(Color.mimiLine)
                        HStack(alignment: .firstTextBaseline) {
                            Text("Without the swap")
                                .mimiText(.bodySmall)
                                .foregroundStyle(Color.mimiInkMuted)
                            Spacer()
                            Text(Format.money(originalTotal))
                                .mimiText(.label)
                                .strikethrough()
                                .foregroundStyle(Color.mimiInkMuted)
                        }
                    }
                    if let savings, savings > 0 {
                        Text("You're saving \(Format.money(savings)) tonight")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiSavings)
                            .contentTransition(.numericText(value: Double(savings)))
                            .animation(.snappy, value: savings)
                    }
                }
                .padding(Space.lg)
                .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
                .accessibilityElement(children: .combine)

                ProgressView(value: Double(list.rows.count - itemsLeft), total: Double(max(list.rows.count, 1)))
                    .tint(Color.mimiAccent)
                    .animation(.snappy, value: itemsLeft)
                    .accessibilityHidden(true)

                HStack {
                    Text(itemsLeft == 0 ? "All done. Enjoy dinner." : "\(itemsLeft) of \(list.rows.count) items left")
                        .mimiText(.label)
                        .foregroundStyle(itemsLeft == 0 ? Color.mimiAccent : Color.mimiInk)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: itemsLeft)
                    Spacer()
                    ShareLink(
                        item: listShareText(meal: chosen, servings: servings, list: list),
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

                if itemsLeft == 0 && !list.rows.isEmpty {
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
                        Label("Start cooking", systemImage: "frying.pan")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .transition(.opacity)
                }

                ForEach(groupByAisle(list.rows)) { group in
                    aisleSection(group)
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    SourceLabel(text: chosen.priceSource)
                    AllergenNote()
                    Button {
                        showPrices = true
                    } label: {
                        Label("Prices off? Enter what you pay", systemImage: "tag")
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
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .bouncy, value: itemsLeft == 0)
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
            HStack {
                Text(group.aisle.rawValue)
                    .mimiText(.eyebrow)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(left == 0 ? "Done" : "\(left) left")
                    .mimiText(.eyebrow)
                    .foregroundStyle(left == 0 ? Color.mimiAccent : Color.mimiSavings)
                    .padding(.horizontal, Space.sm)
                    .padding(.vertical, 2)
                    .background(left == 0 ? Color.mimiSurfaceAccent : Color.mimiHighlight.opacity(0.15), in: Capsule())
            }
            .padding(.top, Space.md)
            .padding(.bottom, Space.xs)

            let ordered = group.rows.filter { !appState.checkedRowIds.contains($0.id) }
                + group.rows.filter { appState.checkedRowIds.contains($0.id) }
            ForEach(Array(ordered.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Color.mimiLine) }
                SwipeToCheck(
                    isChecked: appState.checkedRowIds.contains(row.id),
                    onToggle: { toggle(row.id) }
                ) {
                    GroceryRowView(
                        row: row,
                        isChecked: appState.checkedRowIds.contains(row.id),
                        onToggle: { toggle(row.id) }
                    )
                }
                .contextMenu {
                    if let item = priceable.first(where: { $0.id == UserPrices.key(row.name) }) {
                        Button("Edit price", systemImage: "tag") { editing = item }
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
