import SwiftUI
import MimiCore

struct GroceryListView: View {
    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState

    @State private var phase: LoadPhase<(chosen: Meal, original: Meal?)?> = .loading
    @State private var attempt = 0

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
                    actionTitle: "Go to Discover",
                    action: { appState.selectedTab = .discover }
                )
            case .loaded(let loaded?):
                content(chosen: loaded.chosen, original: loaded.original)
            }
        }
        .mimiScreen()
        .toolbar(.hidden, for: .navigationBar)
        .task(id: "\(activeMealId ?? "none")-\(appState.currentMealId ?? "none")-\(attempt)") {
            guard let activeMealId else {
                phase = .loaded(nil)
                return
            }
            phase = .loading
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

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                VStack(alignment: .leading, spacing: Space.sm) {
                    Text("Grocery list")
                        .mimiText(.title)
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("For \(chosen.name.lowercased()) · \(servings) serving\(servings == 1 ? "" : "s")")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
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
                    }
                }
                .padding(Space.lg)
                .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
                .accessibilityElement(children: .combine)

                VStack(spacing: 0) {
                    ForEach(Array(list.rows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 { Divider().overlay(Color.mimiLine) }
                        GroceryRowView(
                            row: row,
                            isChecked: appState.checkedRowIds.contains(row.id),
                            onToggle: { appState.toggleChecked(row.id) }
                        )
                    }
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    SourceLabel(text: chosen.priceSource)
                    AllergenNote()
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
        }
    }
}
