import SwiftUI
import MimiCore

/// The scaled ingredient list, one tap away while cooking.
struct CookIngredientsSheet: View {
    let meal: Meal
    let servings: Int

    var body: some View {
        let scaled = scaleMeal(meal, servings: servings)
        NavigationStack {
            List(scaled.ingredients, id: \.ingredient.id) { item in
                HStack {
                    Text(item.ingredient.name)
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInk)
                    Spacer()
                    Text(Format.quantity(item.quantity, unit: item.ingredient.unit))
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                }
                .listRowBackground(Color.mimiSurface)
                .accessibilityElement(children: .combine)
            }
            .scrollContentBackground(.hidden)
            .background(Color.mimiBg)
            .navigationTitle("For \(servings) serving\(servings == 1 ? "" : "s")")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
