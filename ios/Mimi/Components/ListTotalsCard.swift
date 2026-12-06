import SwiftUI
import MimiCore

/// The top of a grocery list: one number, what you'll pay at the register, and under it the saving.
struct ListTotalsCard: View {
    /// Rows still to buy (not at home).
    let toBuy: [GroceryRow]
    /// Saved against the original, and what it's saved against ("the salmon grain bowl").
    let savedCents: Int?
    let savedAgainst: String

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
                }
            }
            .accessibilityElement(children: .combine)

            if let savedCents, savedCents > 0 {
                Text("\(Format.money(savedCents)) less than \(savedAgainst)")
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiSavings)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
