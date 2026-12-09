import SwiftUI
import MimiCore

/// The top of a grocery list: one number, what you'll pay at the register.
struct ListTotalsCard: View {
    /// Rows still to buy (not at home).
    let toBuy: [GroceryRow]
    /// True when the list was just made: the total counts up from $0 with one glint.
    var arriving = false
    /// Called once the arrival has started, so it plays only once.
    var onArrived: () -> Void = {}

    /// What the figure shows while counting up; nil shows the total as it is.
    @State private var counted: Double?
    @State private var shine = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(toBuy: [GroceryRow], arriving: Bool = false, onArrived: @escaping () -> Void = {}) {
        self.toBuy = toBuy
        self.arriving = arriving
        self.onArrived = onArrived
        // Start at $0 on the very first frame, so the total never flashes before counting up.
        _counted = State(initialValue: arriving && !UIAccessibility.isReduceMotionEnabled ? 0 : nil)
    }

    var body: some View {
        let total = checkout(toBuy)

        VStack(alignment: .leading, spacing: 2) {
            if toBuy.isEmpty {
                Text("Nothing to buy")
                    .mimiText(.heading)
                    .foregroundStyle(Color.mimiInk)
            } else {
                // Counts to a new total (servings, pantry) instead of jumping.
                // Money is set in the sans, like every price.
                CountingMoney(cents: counted ?? Double(total.registerCents))
                    .font(MimiFont.sans(34, .bold, relativeTo: .largeTitle))
                    .monospacedDigit()
                    .foregroundStyle(Color.mimiInk)
                    .animation(Motion.settle, value: total.registerCents)
                    .shineOnce(trigger: shine)
                // Why it's more than the price a serving: you buy whole cans and bags.
                Text(total.leftoverCents > 0 ? "Estimated at the register, in whole packs" : "Estimated at the register")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            guard arriving else { return }
            onArrived()
            guard !reduceMotion else { return }
            let target = Double(checkout(toBuy).registerCents)
            withAnimation(Motion.reveal.delay(0.15)) { counted = target } completion: { counted = nil }
            shine += 1
        }
    }
}
