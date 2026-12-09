import MimiCore

/// Everything worked out from prices, preferences, pantry and servings: the priced meals, the
/// picks, the daily order, and what each meal's list comes to. Built once when one of those
/// changes, never while a screen draws.
struct Catalog: Equatable {
    /// Every meal, priced for the person's region and their own prices.
    let meals: [Meal]
    /// Every meal Mimi may pick: allowed, keeping the PickPromise, best first for the goal.
    let picks: [Meal]
    /// The order the daily pick walks through, cravings taken in turn.
    let rotation: [Meal]
    /// What each meal's list comes to at the register in whole packs, and what of that is left
    /// over, before it's chosen.
    let listTotals: [String: Checkout]

    static let empty = Catalog(meals: [], picks: [], rotation: [], listTotals: [:])

    init(meals: [Meal], picks: [Meal], rotation: [Meal], listTotals: [String: Checkout]) {
        self.meals = meals
        self.picks = picks
        self.rotation = rotation
        self.listTotals = listTotals
    }

    init(userPrices: UserPrices, priceRegion: PriceRegion?, preferences: Preferences, pantry: Pantry, servings: Int) {
        let meals = applyingUserPrices(applyingRegion(Fixtures.meals, priceRegion), userPrices)
        let picks = pickableMeals(meals, preferences: preferences, pantry: pantry)
        self.init(
            meals: meals,
            picks: picks,
            rotation: dailyRotation(picks),
            listTotals: Dictionary(uniqueKeysWithValues: meals.map { meal in
                (meal.id, checkout(splitList(buildList([meal], servings: servings), haveRowIds: [], pantry: pantry).toBuy))
            })
        )
    }
}
