import SwiftUI
import MimiCore

/// The List tab: tonight's list or this week's plan.
struct ListTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState
        let planned = appState.weekPlan.picks.count

        VStack(spacing: 0) {
            // Each list owns one bold color, edge to edge: tomato for tonight, yolk for the week,
            // basil for the pantry. You know where you are before you read a word.
            VStack(alignment: .leading, spacing: Space.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(bandTitle)
                        .mimiText(.display)
                        .accessibilityAddTraits(.isHeader)
                    Text(bandLine(planned: planned))
                        .mimiText(.body)
                        .opacity(0.85)
                        .lineLimit(2)
                }
                .foregroundStyle(bandInk)
                .contentTransition(.opacity)
                MimiSegmented(selection: $appState.listMode, options: [
                    (ListMode.tonight, "Today"),
                    (ListMode.week, planned == 0 ? "This week" : "This week · \(planned)"),
                    (ListMode.pantry, "Pantry"),
                ], pillColor: .mimiSurfaceInverse)
                // The bands are fixed tomato, yolk and basil in both modes, so the switch on them
                // stays cream with an espresso pill; in dark mode the pill would vanish into the track.
                .environment(\.colorScheme, .light)
                // Three words that must stay on one line each; past xxxLarge they break mid-word.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Which list")
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.md)
            .padding(.bottom, Space.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bandColor.ignoresSafeArea(edges: .top))
            .animation(.easeOut(duration: 0.25), value: appState.listMode)

            switch appState.listMode {
            case .tonight: GroceryListView(showsHeader: false)
            case .week: WeekPlanView()
            case .pantry: PantryView(embedded: true)
            }
        }
        .background(Color.mimiBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sensoryFeedback(.selection, trigger: appState.listMode)
        // Lives here, not on the week view, so it stays up when removing the last dinner
        // swaps the plan for its empty state.
        .toast($appState.weekToast) { appState.undoWeekRemoval() }
    }

    private var bandColor: Color {
        switch appState.listMode {
        case .tonight: .mimiActionFill
        case .week: .mimiHighlight
        case .pantry: .mimiAccentFill
        }
    }

    private var bandInk: Color { appState.listMode == .week ? .mimiSurfaceInverse : .mimiOnDark }

    private var bandTitle: String {
        switch appState.listMode {
        case .tonight: "Today’s list"
        case .week: "This week"
        case .pantry: "Your pantry"
        }
    }

    private func bandLine(planned: Int) -> String {
        let servings = appState.servings
        let each = "\(servings) serving\(servings == 1 ? "" : "s")"
        switch appState.listMode {
        case .tonight:
            guard let id = appState.chosenMealId, let meal = appState.meals.first(where: { $0.id == id }) else {
                return "Swap a dinner and its list lands here."
            }
            return "For \(meal.name.lowercased()) · \(each)"
        case .week:
            return planned == 0 ? "Up to 7 dinners, shopped on one list." : "\(planned) of 7 dinners · \(each) each"
        case .pantry:
            return "What you always have. Left off every list."
        }
    }
}

/// Up to seven dinners, shopped for on one list: shared ingredients merged, sorted by aisle,
/// with the week's saving against the original cravings.
struct WeekPlanView: View {
    @Environment(AppState.self) private var appState
    @State private var cookingMeal: Meal?
    @State private var showPantry = false

    var body: some View {
        let summary = weekSummary(appState.weekPlan, meals: appState.meals, servings: appState.servings)

        Group {
            if summary.dinners.isEmpty {
                EmptyStateView(
                    title: "Plan your week",
                    message: "Add dinners from any recipe or the ••• menu on the Choice tab. Mimi shops them all on one list, sorted by aisle.",
                    actionTitle: "See today’s swap",
                    action: { appState.selectedTab = .tonight },
                    art: "empty-week"
                )
            } else {
                content(summary)
            }
        }
        .mimiScreen()
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(item: $cookingMeal) { CookModeView(meal: $0, servings: appState.servings) }
        .sheet(isPresented: $showPantry) {
            NavigationStack { PantryView() }
        }
    }

    private func content(_ summary: WeekSummary) -> some View {
        // What's already at home comes off the week's list too.
        let split = splitList(summary.list, haveRowIds: appState.weekHaveRowIds, pantry: appState.pantry)
        let rows = split.toBuy
        let left = rows.filter { !appState.weekCheckedRowIds.contains($0.id) }.count
        let servings = appState.servings

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: Space.md) {
                        ForEach(summary.dinners) { dinnerCard($0) }
                    }
                    .padding(.horizontal, Space.xl)
                }
                .padding(.horizontal, -Space.xl)

                totals(summary, split: split)

                AdaptiveRow {
                    Text(left == 0 ? "All bought. Enjoy the week’s dinners." : "\(left) of \(rows.count) items left")
                        .mimiText(.label)
                        .foregroundStyle(left == 0 ? Color.mimiAccent : Color.mimiInk)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: left)
                } trailing: {
                    ShareLink(item: weekShareText(summary, rows: rows, servings: servings), subject: Text("Mimi · this week")) {
                        Label("Share list", systemImage: "square.and.arrow.up")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiInk)
                            .padding(.horizontal, Space.lg)
                            .frame(minHeight: 44)
                            .background(Color.mimiSurface, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.mimiLine))
                    }
                }

                ProgressView(value: Double(rows.count - left), total: Double(max(rows.count, 1)))
                    .tint(Color.mimiAccent)
                    .animation(.snappy, value: left)
                    .accessibilityHidden(true)

                if appState.pantry.isEmpty {
                    PantryPrompt { showPantry = true }
                }

                ForEach(groupByAisle(rows)) { aisleSection($0) }

                AtHomeSection(rows: split.atHome, marked: appState.weekHaveRowIds) { row in
                    withAnimation(.snappy) {
                        if appState.weekHaveRowIds.contains(row.id) {
                            appState.toggleWeekHave(row.id)
                        } else {
                            appState.pantry.set(row.name, false)
                        }
                    }
                }

                if !appState.weekPlan.isFull {
                    LeftoverSection(
                        dinners: dinnersForLeftovers(
                            rows, among: appState.meals, servings: servings,
                            excluding: Set(summary.dinners.map(\.id))
                        ),
                        leftoverCents: checkout(rows).leftoverCents,
                        onAdd: { appState.addToWeek($0.id, replacing: $0.id) }
                    )
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    SourceLabel(text: priceSourceLabel(meals: summary.dinners))
                    AllergenNote()
                }

                Button("Clear this week", role: .destructive) {
                    withAnimation(.snappy) {
                        appState.weekPlan.clear()
                        appState.weekCheckedRowIds = []
                        appState.weekHaveRowIds = []
                    }
                }
                .mimiText(.label)
                .frame(minHeight: 44)
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .sensoryFeedback(.success, trigger: left) { old, new in old > 0 && new == 0 }
    }

    private func dinnerCard(_ meal: Meal) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            MealPhotoView(meal: meal, monogramSize: 28)
                .frame(width: 148, height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    Button {
                        appState.removeFromWeek(meal)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.mimiInk)
                            .frame(width: 26, height: 26)
                            .background(Color.mimiSurface.opacity(0.95), in: Circle())
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(MimiPressStyle())
                    .accessibilityLabel("Remove \(meal.name) from this week")
                }
            Text(meal.name)
                .font(.custom(MimiFont.serif, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.mimiInk)
                .lineLimit(2, reservesSpace: true)
            Button {
                cookingMeal = meal
            } label: {
                Label { Text("Cook") } icon: { MiIcon(.cook, size: 17, relativeTo: .subheadline) }
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiAction)
                    .frame(minHeight: 32)
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityLabel("Cook \(meal.name)")
        }
        .frame(width: 148, alignment: .leading)
    }

    private func totals(_ summary: WeekSummary, split: SplitList) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            AdaptiveRow {
                Text("Week total")
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInkMuted)
            } trailing: {
                Text(Format.money(summary.list.totalCents))
                    .mimiText(.data)
                    .foregroundStyle(Color.mimiInk)
                    .contentTransition(.numericText(value: Double(summary.list.totalCents)))
                    .animation(.snappy, value: summary.list.totalCents)
            }
            if summary.savedCents > 0 {
                Divider().overlay(Color.mimiLine)
                AdaptiveRow {
                    Text("The original cravings")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                } trailing: {
                    Text(Format.money(summary.originalTotalCents))
                        .mimiText(.label)
                        .strikethrough()
                        .foregroundStyle(Color.mimiInkMuted)
                }
                Text("You’re saving \(Format.money(summary.savedCents)) this week")
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiSavings)
            }
            if !split.atHome.isEmpty {
                Divider().overlay(Color.mimiLine)
                AdaptiveRow {
                    Text("To buy this week")
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiInk)
                } trailing: {
                    Text(Format.money(split.toBuyCents))
                        .mimiText(.data)
                        .foregroundStyle(Color.mimiAction)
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
    }

    private func aisleSection(_ group: AisleGroup) -> some View {
        let ordered = group.rows.filter { !appState.weekCheckedRowIds.contains($0.id) }
            + group.rows.filter { appState.weekCheckedRowIds.contains($0.id) }

        return VStack(spacing: 0) {
            AdaptiveRow {
                Text(group.aisle.rawValue)
                    .mimiText(.eyebrow)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
            } trailing: {
            }
            .padding(.top, Space.md)
            .padding(.bottom, Space.xs)

            ForEach(Array(ordered.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Color.mimiLine) }
                SwipeToCheck(
                    isChecked: appState.weekCheckedRowIds.contains(row.id),
                    onToggle: { toggle(row.id) },
                    onHome: { withAnimation(.snappy) { appState.toggleWeekHave(row.id) } }
                ) {
                    GroceryRowView(
                        row: row,
                        isChecked: appState.weekCheckedRowIds.contains(row.id),
                        onToggle: { toggle(row.id) }
                    )
                }
            }
        }
        .padding(.horizontal, Space.lg)
        .padding(.bottom, Space.xs)
        .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
    }

    private func toggle(_ rowId: String) {
        SoundEffects.shared.play(.tick)
        withAnimation(.snappy) { appState.toggleWeekChecked(rowId) }
    }

    private func weekShareText(_ summary: WeekSummary, rows: [GroceryRow], servings: Int) -> String {
        var lines = ["Mimi · this week · \(summary.dinners.count) dinners, \(servings) serving\(servings == 1 ? "" : "s") each", ""]
        lines += summary.dinners.map { "• \($0.name)" }
        lines.append("")
        for group in groupByAisle(rows) {
            lines.append(group.aisle.rawValue)
            for row in group.rows {
                lines.append("☐ \(row.name), \(Format.quantity(row.quantity, unit: row.unit)) · \(Format.money(row.priceCents))")
            }
            lines.append("")
        }
        lines.append("To buy: \(Format.money(rows.reduce(0) { $0 + $1.priceCents }))")
        lines.append("\(priceSourceLabel(meals: summary.dinners)). Check labels for allergens.")
        return lines.joined(separator: "\n")
    }
}
