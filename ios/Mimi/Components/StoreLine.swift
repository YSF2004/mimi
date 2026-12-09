import Foundation
import MimiCore

extension AppState {
    /// Why the list costs more than the price a serving, said before anyone taps: the store sells
    /// whole packs, and what the meal doesn't use is left for other meals. The same sentence on
    /// the pick and the dish, and the same total as the list.
    func storeLine(for meal: Meal) -> String {
        let total = storeCheckout(for: meal)
        guard total.registerCents > 0 else { return "Everything’s already at home." }
        let people = "\(servings) serving\(servings == 1 ? "" : "s")"
        let store = "About \(Format.approxMoney(total.registerCents)) at the store for \(people)"
        // Under a dollar left over isn't worth a clause. Whole dollars, so it reads "about $7",
        // not "about $7.00": it's a rough share of an estimate.
        guard total.leftoverCents >= 100 else { return store + "." }
        let leftover = Int((Double(total.leftoverCents) / 100).rounded())
        return store + "; about $\(leftover) of it is left for other meals."
    }
}
