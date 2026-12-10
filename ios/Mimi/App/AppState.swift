import SwiftUI
import Observation
import MimiCore
import WidgetKit

/// What the person has told Mimi and what they're doing with today's meal. All of it persists
/// across launches; where they are in the app lives in Router.
@MainActor
@Observable
final class AppState {
    /// The one the app shows. Siri, Shortcuts and the Lock Screen's Got it reach it here, since
    /// they run in the app's process but outside its views.
    static let shared = AppState()

    var servings: Int { didSet { save(); refreshCatalog(); syncShoppingTrip() } }
    /// Today's dinner: the grocery list is built from it.
    var chosenMealId: String? { didSet { save(); syncShoppingTrip() } }
    var checkedRowIds: Set<String> { didSet { save(); syncShoppingTrip() } }
    var savedMealIds: [String] { didSet { save() } }
    /// Whether we've already offered the daily reminder (offered once, after the first list).
    var reminderOffered: Bool { didSet { save() } }
    /// Whether the person has seen (or used) the swipe hint on Tonight.
    var swipeHintSeen: Bool { didSet { save() } }
    /// Goal and foods to skip, set in onboarding. Nil until the person finishes it.
    var preferences: Preferences? { didSet { save(); syncWidget(); refreshCatalog() } }
    /// Interface sounds (receipt print, stamp, tick, pop). Off by default: the app is silent unless the
    /// person turns Sounds on in the ••• menu. The silent switch still wins when they are on.
    var soundsOn: Bool {
        didSet {
            save()
            SoundEffects.shared.isEnabled = soundsOn
        }
    }
    /// Prices the person entered for ingredients ("$3.49 for a dozen eggs"). Stored on this device only.
    var userPrices: UserPrices { didSet { save(); syncWidget(); refreshCatalog() } }
    /// The Census region the person shops in, so prices come from the closest data (nil: U.S. averages).
    var priceRegion: PriceRegion? { didSet { save(); syncWidget(); refreshCatalog() } }
    /// What the person always keeps at home; left off every list. Meal prices don't change.
    var pantry: Pantry { didSet { save(); syncWidget(); refreshCatalog(); syncShoppingTrip() } }
    /// Rows marked "already at home" for today's list.
    var haveRowIds: Set<String> { didSet { save(); syncShoppingTrip() } }
    /// What the person seems to like, for "For you". Learned on this device only.
    var taste: TasteProfile { didSet { save() } }
    /// The day Mimi was first opened: the daily pick starts its rotation here, so everyone's
    /// first evening opens on the strongest swap rather than wherever the calendar happens to be.
    let firstDay: Date

    var effectivePreferences: Preferences { preferences ?? .standard }

    /// Picks, the daily order and list totals, rebuilt only when an input changes.
    private(set) var catalog = Catalog.empty

    /// Every meal, priced with the person's own prices where they've set one.
    var meals: [Meal] { catalog.meals }

    private func refreshCatalog() {
        catalog = Catalog(
            userPrices: userPrices, priceRegion: priceRegion,
            preferences: effectivePreferences, pantry: pantry, servings: servings
        )
    }

    /// Changes whenever a price is edited, so screens know to reload.
    var pricesVersion: Int {
        var hasher = Hasher()
        hasher.combine(userPrices)
        hasher.combine(priceRegion)
        return hasher.finalize()
    }

    func setPrice(_ price: UserPrice?, for ingredientName: String) {
        userPrices[ingredientName] = price
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey = "mimi.app-state.v1"

    private struct Snapshot: Codable {
        var servings: Int
        var chosenMealId: String?
        var checkedRowIds: [String]
        var savedMealIds: [String]
        // Optional so snapshots saved by earlier versions still decode.
        var reminderOffered: Bool?
        var preferences: Preferences?
        var userPrices: UserPrices?
        var pantry: Pantry?
        var haveRowIds: [String]?
        /// Stored under a new name so every install starts muted; the old `soundsOn` key is ignored.
        var soundsEnabled: Bool?
        var swipeHintSeen: Bool?
        var taste: TasteProfile?
        var firstDay: Date?
        var priceRegion: PriceRegion?
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let snapshot = defaults.data(forKey: "mimi.app-state.v1")
            .flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) }
        servings = snapshot?.servings ?? 1
        chosenMealId = snapshot?.chosenMealId
        checkedRowIds = Set(snapshot?.checkedRowIds ?? [])
        savedMealIds = snapshot?.savedMealIds ?? []
        reminderOffered = snapshot?.reminderOffered ?? false
        preferences = snapshot?.preferences
        userPrices = snapshot?.userPrices ?? UserPrices()
        priceRegion = snapshot?.priceRegion
        soundsOn = snapshot?.soundsEnabled ?? false
        swipeHintSeen = snapshot?.swipeHintSeen ?? false
        pantry = snapshot?.pantry ?? Pantry()
        haveRowIds = Set(snapshot?.haveRowIds ?? [])
        taste = snapshot?.taste ?? TasteProfile()
        firstDay = snapshot?.firstDay ?? .now
        SoundEffects.shared.isEnabled = soundsOn
        refreshCatalog()
        if snapshot?.firstDay == nil { save() }
        syncWidget()
        // Picks up a shop left on the Lock Screen when Mimi last closed.
        syncShoppingTrip()
    }

    /// Teaches "For you" something about a dish.
    func noteTaste(_ signal: TasteSignal, mealId: String) {
        guard let meal = meals.first(where: { $0.id == mealId }) else { return }
        taste.record(signal, for: meal)
    }

    /// Makes `mealId` today's meal. Returns true the first time ever, when the daily reminder
    /// should be offered once the list closes (Router.listMade shows the list).
    @discardableResult
    func choose(_ mealId: String) -> Bool {
        // A different dinner starts with a clean list: rows are keyed by ingredient, so
        // yesterday's checked rice must not show up as already bought today.
        if mealId != chosenMealId {
            checkedRowIds = []
            haveRowIds = []
            noteTaste(.swapped, mealId: mealId)
        }
        chosenMealId = mealId
        guard !reminderOffered else { return false }
        reminderOffered = true
        return true
    }

    /// What the list for `meal` comes to at the register in whole packs, and what of that is left
    /// over: the same numbers the list shows, so the pick and the dish can say them up front.
    /// The meal already on the list also counts what's been marked at home there; any other meal
    /// is worked out once in the catalog.
    func storeCheckout(for meal: Meal) -> Checkout {
        if meal.id == chosenMealId {
            let list = buildList([meal], servings: servings)
            return checkout(splitList(list, haveRowIds: haveRowIds, pantry: pantry).toBuy)
        }
        return catalog.listTotals[meal.id] ?? checkout([])
    }

    /// Dinner is done: tonight's list closes, so the list bar goes away until the next pick.
    func finishDinner(_ mealId: String) {
        guard mealId == chosenMealId else { return }
        noteTaste(.cooked, mealId: mealId)
        chosenMealId = nil
        checkedRowIds = []
        haveRowIds = []
    }

    func toggleChecked(_ rowId: String) {
        if checkedRowIds.contains(rowId) {
            checkedRowIds.remove(rowId)
        } else {
            checkedRowIds.insert(rowId)
        }
    }

    /// Ticks a row off, from the Lock Screen. Never unticks: two quick taps tick it once.
    func markBought(_ rowId: String) {
        guard !checkedRowIds.contains(rowId) else { return }
        checkedRowIds.insert(rowId)
    }

    /// Hands the shop's Live Activity what's left on today's list, in aisle order.
    private func syncShoppingTrip() {
        guard let meal = chosenMealId.flatMap({ id in meals.first { $0.id == id } }) else {
            ShoppingTrip.sync(nil)
            return
        }
        let split = splitList(buildList([meal], servings: servings), haveRowIds: haveRowIds, pantry: pantry)
        let progress = shoppingProgress(toBuy: split.toBuy, checked: checkedRowIds)
        ShoppingTrip.sync(ShoppingTrip.Trip(mealId: meal.id, mealName: meal.name, progress: progress))
    }

    func isSaved(_ mealId: String) -> Bool {
        savedMealIds.contains(mealId)
    }

    func toggleSaved(_ mealId: String) {
        if let index = savedMealIds.firstIndex(of: mealId) {
            savedMealIds.remove(at: index)
            noteTaste(.unsaved, mealId: mealId)
        } else {
            savedMealIds.append(mealId)
            noteTaste(.saved, mealId: mealId)
        }
    }

    /// Marks a row "already at home" for today's list (or puts it back on the list).
    func toggleHave(_ rowId: String) {
        if haveRowIds.contains(rowId) { haveRowIds.remove(rowId) } else { haveRowIds.insert(rowId) }
    }

    /// Every meal Mimi may pick for this person: allowed by their foods to skip, keeping the
    /// PickPromise, best first for their goal. Choice and Browse both show exactly these.
    var picks: [Meal] { catalog.picks }

    /// The order the daily pick walks through, cravings taken in turn. pick(on:) is that day's
    /// meal, on Choice, the widget and the reminder.
    var dailyMeals: [Meal] { catalog.rotation }

    func pick(on date: Date) -> Meal? {
        todaysPick(dailyMeals, on: date, from: firstDay)
    }

    /// Hands the widget what it needs (goal, skips, prices) and refreshes it.
    private func syncWidget() {
        SharedStore.write(WidgetSnapshot(
            preferences: effectivePreferences,
            userPrices: userPrices,
            pantry: pantry,
            firstDay: firstDay,
            priceRegion: priceRegion
        ))
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func save() {
        let snapshot = Snapshot(
            servings: servings,
            chosenMealId: chosenMealId,
            checkedRowIds: Array(checkedRowIds),
            savedMealIds: savedMealIds,
            reminderOffered: reminderOffered,
            preferences: preferences,
            userPrices: userPrices,
            pantry: pantry,
            haveRowIds: Array(haveRowIds),
            soundsEnabled: soundsOn,
            swipeHintSeen: swipeHintSeen,
            taste: taste,
            firstDay: firstDay,
            priceRegion: priceRegion
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: storageKey)
        }
    }
}

private struct MealRepositoryKey: EnvironmentKey {
    static let defaultValue: any MealRepository = LocalMealRepository()
}

extension EnvironmentValues {
    /// The data source screens read from. Swap in a live-pricing repository here later.
    var mealRepository: any MealRepository {
        get { self[MealRepositoryKey.self] }
        set { self[MealRepositoryKey.self] = newValue }
    }
}
