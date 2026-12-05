import SwiftUI
import MimiCore

/// The top of a grocery list, built around one number: about what you'll pay at the register.
/// What the dinners use, what's saved, what's already at home and what's left over sit under it
/// in small type, so there's never a question of which total is "what I pay".
struct ListTotalsCard: View {
    /// Rows still to buy (not at home).
    let toBuy: [GroceryRow]
    /// What the dinners use, at home or not.
    let usesCents: Int
    /// "This dinner uses" / "These dinners use".
    let usesLabel: String
    let atHomeCents: Int
    /// Saved against the original, and what it's saved against ("the salmon grain bowl").
    let savedCents: Int?
    let savedAgainst: String
    /// What the best leftover dinner uses, to point at the "Use what's left" card.
    let leftoverDinnerCents: Int?
    var onLeftovers: (() -> Void)?

    var body: some View {
        let total = checkout(toBuy)

        VStack(alignment: .leading, spacing: Space.md) {
            VStack(alignment: .leading, spacing: Space.xs) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(toBuy.isEmpty ? "Nothing to buy" : total.leftoverCents > 0 ? "At the register, about" : "To buy, about")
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

                usesLine
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .fixedSize(horizontal: false, vertical: true)

                if atHomeCents > 0 {
                    Text("\(Format.money(atHomeCents)) of it is already at home, so it isn’t counted.")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if total.leftoverCents > 0 {
                Divider().overlay(Color.mimiLine)
                leftoverLine(total.leftoverCents)
            }
        }
        .padding(Space.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
    }

    /// "This dinner uses $2.73 · $6.99 less than the salmon grain bowl", the saving in green.
    private var usesLine: Text {
        let uses = Text("\(usesLabel) \(Format.money(usesCents))")
        guard let savedCents, savedCents > 0 else { return uses }
        return uses
            + Text(" · ")
            + Text("\(Format.money(savedCents)) less than \(savedAgainst)").foregroundStyle(Color.mimiSavings)
    }

    @ViewBuilder
    private func leftoverLine(_ leftoverCents: Int) -> some View {
        let left = "Whole packs leave about \(Format.approxMoney(leftoverCents)) over."
        if let leftoverDinnerCents, let onLeftovers {
            Button(action: onLeftovers) {
                HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                    (Text(left + " ") + Text("A second dinner uses \(Format.money(leftoverDinnerCents)) of it.").foregroundStyle(Color.mimiInk))
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Image(systemName: "arrow.down")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows the dinner")
        } else {
            Text(left + " Some of it keeps for another day.")
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
