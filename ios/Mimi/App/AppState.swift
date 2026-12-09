import SwiftUI
import Observation
import MimiCore
import WidgetKit

enum AppTab: Hashable {
    case tonight, browse, list
}

/// Opens a meal's detail page from any tab's navigation stack.
struct MealRoute: Hashable {
    let mealId: String
}

/// Shared app state. Everything except the selected tab persists across launches.
@Observable
final class AppState {
    var selectedTab: AppTab = .tonight

    var servings: Int { didSet { save() } }
    /// Today's dinner: the grocery list is built from it.
    var chosenMealId: String? { didSet { save() } }
    var checkedRowIds: Set<String> { didSet { save() } }
    var savedMealIds: [String] { didSet { save() } }
    /// Whether we've already offered the daily reminder (offered once, after the first list).
    var reminderOffered: Bool { didSet { save() } }
    /// Whether the person has seen (or used) the swipe hint on Tonight.
    var swipeHintSeen: Bool { didSet { save() } }
    /// Shows the one-time reminder offer; not persisted.
    var showReminderOffer = false
    /// Set by the first list; shown when the list sheet closes. Not persisted.
    var pendingReminderOffer = false
    /// Goal and foods to skip, set in onboarding. Nil until the person finishes it.
    var preferences: Preferences? { didSet { save(); syncWidget() } }
    /// Interface sounds (receipt print, stamp, tick, pop). Off by default: the app is silent unless the
    /// person turns Sounds on in the ••• menu. The silent switch still wins when they are on.
    var soundsOn: Bool {
        didSet {
            save()
            SoundEffects.shared.isEnabled = soundsOn
        }
    }
    /// Shows the grocery list as a sheet over whatever screen chose the meal; not persisted.
    var showList = false
    /// The button the list sheet zooms out of (a zoomSource id), so the list grows from the tap.
    var listSource = ""
    /// Shows the preferences sheet from Tonight; not persisted.
    var showPreferences = false

    /// Prices the person entered for ingredients ("$3.49 for a dozen eggs"). Stored on this device only.
    var userPrices: UserPrices { didSet { save(); syncWidget() } }
    /// The Census region the person shops in, so prices come from the closest data (nil: U.S. averages).
    var priceRegion: PriceRegion? { didSet { save(); syncWidget() } }
    /// What the person always keeps at home; left off every list. Meal prices don't change.
    var pantry: Pantry { didSet { save(); syncWidget() } }
    /// Rows marked "already at home" for today's list.
    var haveRowIds: Set<String> { didSet { save() } }
    /// What the person seems to like, for "For you". Learned on this device only.
    var taste: TasteProfile { didSet { save() } }
    /// The day Mimi was first opened: the daily pick starts its rotation here, so everyone's
    /// first evening opens on the strongest swap rather than wherever the calendar happens to be.
    let firstDay: Date

    var effectivePreferences: Preferences { preferences ?? .standard }

    /// Every meal, priced with the person's own prices where they've set one.
    var meals: [Meal] { applyingUserPrices(applyingRegion(Fixtures.meals, priceRegion), userPrices) }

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
        if snapshot?.firstDay == nil { save() }
        syncWidget()
    }

    /// Teaches "For you" something about a dish.
    func noteTaste(_ signal: TasteSignal, mealId: String) {
        guard let meal = meals.first(where: { $0.id == mealId }) else { return }
        taste.record(signal, for: meal)
    }

    /// Picks today's dinner and slides its list up over the current screen, so the person never
    /// loses their place. The first time, the daily reminder is offered once the list closes.
    func choose(_ mealId: String) {
        // A different dinner starts with a clean list: rows are keyed by ingredient, so
        // yesterday's checked rice must not show up as already bought today.
        if mealId != chosenMealId {
            checkedRowIds = []
            haveRowIds = []
            noteTaste(.swapped, mealId: mealId)
        }
        chosenMealId = mealId
        if !reminderOffered {
            reminderOffered = true
            pendingReminderOffer = true
        }
        showList = true
    }

    /// Opens the list, zooming out of the button with zoom id `source`.
    func openList(from source: String) {
        listSource = source
        showList = true
    }

    /// What the list for `meal` comes to at the register, in whole packs, before it's chosen: the
    /// same number the list will show, so the button can say it up front.
    func registerCents(for meal: Meal) -> Int {
        checkout(splitList(buildList([meal], servings: servings), haveRowIds: [], pantry: pantry).toBuy).registerCents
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
    var picks: [Meal] {
        pickableMeals(meals, preferences: effectivePreferences, pantry: pantry)
    }

    /// The order the daily pick walks through, cravings taken in turn. pick(on:) is that day's
    /// meal, on Choice, the widget and the reminder.
    var dailyMeals: [Meal] { dailyRotation(picks) }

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
