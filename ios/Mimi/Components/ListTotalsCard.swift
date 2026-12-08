import SwiftUI
import MimiCore

/// The top of a grocery list: one number, what you'll pay at the register.
struct ListTotalsCard: View {
    /// Rows still to buy (not at home).
    let toBuy: [GroceryRow]

    var body: some View {
        let total = checkout(toBuy)

        VStack(alignment: .leading, spacing: Space.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(toBuy.isEmpty ? "Nothing to buy" : "Estimated at the register")
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiInkMuted)
                if !toBuy.isEmpty {
                    Text(Format.approxMoney(total.registerCents))
                        .mimiText(.display)
                        .monospacedDigit()
                        .foregroundStyle(Color.mimiInk)
                        .contentTransition(.numericText(value: Double(total.registerCents)))
                        .animation(.snappy, value: total.registerCents)
                    // Why it's more than the price a serving: you buy whole cans and bags.
                    if total.leftoverCents > 0 {
                        Text("Whole packs, so some is left for next time.")
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
