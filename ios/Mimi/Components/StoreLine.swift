import Foundation
import MimiCore

extension AppState {
    /// Why the list costs more than the price a serving, said before anyone taps: the store sells
    /// whole packs. The same sentence on the pick and the dish.
    func storeLine(for meal: Meal) -> String {
        let cents = registerCents(for: meal)
        guard cents > 0 else { return "Everything’s already at home." }
        let people = "\(servings) serving\(servings == 1 ? "" : "s")"
        return "About \(Format.approxMoney(cents)) at the store for \(people), in whole packs."
    }
}
