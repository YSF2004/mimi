import SwiftUI
import MimiCore

/// The top of a grocery list: one number, what you'll pay at the register. Under it, the saving,
/// and what's left over with a button to the dinner that uses it.
struct ListTotalsCard: View {
    /// Rows still to buy (not at home).
    let toBuy: [GroceryRow]
    /// Saved against the original, and what it's saved against ("the salmon grain bowl").
    let savedCents: Int?
    let savedAgainst: String
    /// Whether there's a "Use what's left" dinner to point at.
    let hasLeftoverDinner: Bool
    var onLeftovers: (() -> Void)?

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

            if total.leftoverCents > 0 {
                Divider().overlay(Color.mimiLine)
                HStack(spacing: Space.md) {
                    Text("About \(Format.approxMoney(total.leftoverCents)) left over")
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if hasLeftoverDinner, let onLeftovers {
                        Button(action: onLeftovers) {
                            Text("Use it")
                                .mimiText(.label)
                                .foregroundStyle(Color.mimiOnDark)
                                .padding(.horizontal, Space.lg)
                                .frame(minHeight: 44)
                                .background(Color.mimiSurfaceInverse, in: Capsule())
                        }
                        .buttonStyle(MimiPressStyle())
                        .accessibilityHint("Shows a dinner that uses it")
                    }
                }
            }
        }
        .padding(Space.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
    }
}
