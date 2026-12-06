import SwiftUI
import MimiCore

/// The List tab: today's list, and nothing else.
struct ListTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Today’s list")
                    .mimiText(.display)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInkMuted)
                    .lineLimit(2)
            }
            .foregroundStyle(Color.mimiInk)
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.md)
            .padding(.bottom, Space.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.mimiBg.ignoresSafeArea(edges: .top))

            GroceryListView(showsHeader: false)
        }
        .background(Color.mimiBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var subtitle: String {
        guard let id = appState.chosenMealId, let meal = appState.meals.first(where: { $0.id == id }) else {
            return "Swap a dinner and its list lands here."
        }
        let servings = appState.servings
        return "For \(meal.name.lowercased()) · \(servings) serving\(servings == 1 ? "" : "s")"
    }
}
