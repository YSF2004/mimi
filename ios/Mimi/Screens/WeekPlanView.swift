import SwiftUI
import MimiCore

/// The List tab: tonight's list or this week's plan.
struct ListTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState
        let planned = appState.weekPlan.picks.count

        VStack(spacing: 0) {
            MimiSegmented(selection: $appState.listMode, options: [
                (ListMode.tonight, "Tonight"),
                (ListMode.week, planned == 0 ? "This week" : "This week · \(planned)"),
            ])
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Which list")
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xs)

            switch appState.listMode {
            case .tonight: GroceryListView()
            case .week: WeekPlanView()
            }
        }
        .background(Color.mimiBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sensoryFeedback(.selection, trigger: appState.listMode)
    }
}

/// Up to seven dinners, shopped for on one list: shared ingredients merged, sorted by aisle,
/// with the week's saving against the original cravings.
struct WeekPlanView: View {
    @Environment(AppState.self) private var appState
    @State private var cookingMeal: Meal?
    @State private var showPantry = false
    @State private var toast: Toast?
    /// The plan as it was before the last removal, for Undo.
    @State private var beforeRemoval: WeekPlan?

    var body: some View {
        let summary = weekSummary(appState.weekPlan, meals: appState.meals, servings: appState.servings)

        Group {
            if summary.dinners.isEmpty {
                EmptyStateView(
                    title: "Plan your week",
                    message: "Add swaps from the More options button on Tonight, or from any meal page. Mimi merges them into one list, sorted by aisle.",
                    actionTitle: "See tonight’s swap",
                    action: { appState.selectedTab = .tonight }
                )
            } else {
                content(summary)
            }
        }
        .mimiScreen()
        .toolbar(.hidden, for: .navigationBar)
        .toast($toast) {
            if let beforeRemoval {
                withAnimation(.snappy) { appState.weekPlan = beforeRemoval }
                self.beforeRemoval = nil
            }
        }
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
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("This week")
                        .mimiText(.title)
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(summary.dinners.count) dinner\(summary.dinners.count == 1 ? "" : "s") · \(servings) serving\(servings == 1 ? "" : "s") each")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: Space.md) {
                        ForEach(summary.dinners) { dinnerCard($0) }
                    }
                    .padding(.horizontal, Space.xl)
                }
                .padding(.horizontal, -Space.xl)

                totals(summary, split: split)

                AdaptiveRow {
                    Text(left == 0 ? "All done. Enjoy the week." : "\(left) of \(rows.count) items left")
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
                        beforeRemoval = appState.weekPlan
                        withAnimation(.snappy) {
                            appState.weekPlan.remove(meal.id)
                            toast = Toast(message: "Removed \(meal.name)", actionTitle: "Undo")
                        }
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
                Label("Cook", systemImage: "frying.pan")
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiAction)
                    .frame(minHeight: 32)
            }
            .buttonStyle(MimiPressStyle())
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
