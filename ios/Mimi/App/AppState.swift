import SwiftUI
import Observation
import MimiCore
import WidgetKit

enum ListMode: Hashable {
    case tonight, week, pantry
}

enum AppTab: Hashable {
    case tonight, browse, list
}

/// Opens a meal's detail page from any tab's navigation stack.
struct MealRoute: Hashable {
    let mealId: String
}

/// Opens the full comparison of a meal against its best swap.
struct CompareRoute: Hashable {
    let originalId: String
}

/// Shared app state. Everything except the selected tab persists across launches.
@Observable
final class AppState {
    var selectedTab: AppTab = .tonight

    var servings: Int { didSet { save() } }
    /// The original tonight's pick was compared against ("without the swap"). Only `choose`
    /// sets it, so browsing other meals never changes tonight's savings.
    var currentMealId: String? { didSet { save() } }
    /// The meal picked on Compare; the grocery list is built from it.
    var chosenMealId: String? { didSet { save() } }
    var checkedRowIds: Set<String> { didSet { save() } }
    var savedMealIds: [String] { didSet { save() } }
    /// Every swap the person chose, for the "saved so far" total and the streak.
    var ledger: SwapLedger { didSet { save(); syncWidget() } }
    /// Whether we've already offered the daily reminder (offered once, after the first swap).
    var reminderOffered: Bool { didSet { save() } }
    /// Whether the person has seen (or used) the swipe hint on Tonight.
    var swipeHintSeen: Bool { didSet { save() } }
    /// Shows the one-time reminder offer; not persisted.
    var showReminderOffer = false
    /// Set by the first swap; shown when the list sheet closes. Not persisted.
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
    /// Shows the preferences sheet from Tonight; not persisted.
    var showPreferences = false

    /// Prices the person entered for ingredients ("$3.49 for a dozen eggs"). Stored on this device only.
    var userPrices: UserPrices { didSet { save(); syncWidget() } }
    /// The Census region the person shops in, so prices come from the closest data (nil: U.S. averages).
    var priceRegion: PriceRegion? { didSet { save(); syncWidget() } }
    /// Dinners planned for the week, shopped for on one combined list.
    var weekPlan: WeekPlan { didSet { save() } }
    var weekCheckedRowIds: Set<String> { didSet { save() } }
    /// What the person always keeps at home; left off every list. Meal prices don't change.
    var pantry: Pantry { didSet { save(); syncWidget() } }
    /// Rows marked "already at home" for tonight's list and for this week's list.
    var haveRowIds: Set<String> { didSet { save() } }
    var weekHaveRowIds: Set<String> { didSet { save() } }
    /// What a takeout dinner for one usually costs this person, in cents. Their own estimate;
    /// nil until they set it. Only used for the "vs takeout" comparison.
    var takeoutCents: Int? { didSet { save() } }
    /// What the person seems to like, for "For you". Learned on this device only.
    var taste: TasteProfile { didSet { save() } }
    /// The day Mimi was first opened: the daily pick starts its rotation here, so everyone's
    /// first evening opens on the strongest swap rather than wherever the calendar happens to be.
    let firstDay: Date
    /// Which list the List tab shows; not persisted.
    var listMode: ListMode = .tonight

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
        var currentMealId: String?
        var chosenMealId: String?
        var checkedRowIds: [String]
        var savedMealIds: [String]
        // Optional so snapshots saved by earlier versions still decode.
        var ledger: SwapLedger?
        var reminderOffered: Bool?
        var preferences: Preferences?
        var userPrices: UserPrices?
        var weekPlan: WeekPlan?
        var weekCheckedRowIds: [String]?
        var pantry: Pantry?
        var haveRowIds: [String]?
        var weekHaveRowIds: [String]?
        var takeoutCents: Int?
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
        currentMealId = snapshot?.currentMealId
        chosenMealId = snapshot?.chosenMealId
        checkedRowIds = Set(snapshot?.checkedRowIds ?? [])
        savedMealIds = snapshot?.savedMealIds ?? []
        ledger = snapshot?.ledger ?? SwapLedger()
        reminderOffered = snapshot?.reminderOffered ?? false
        preferences = snapshot?.preferences
        userPrices = snapshot?.userPrices ?? UserPrices()
        priceRegion = snapshot?.priceRegion
        soundsOn = snapshot?.soundsEnabled ?? false
        swipeHintSeen = snapshot?.swipeHintSeen ?? false
        weekPlan = snapshot?.weekPlan ?? WeekPlan()
        weekCheckedRowIds = Set(snapshot?.weekCheckedRowIds ?? [])
        pantry = snapshot?.pantry ?? Pantry()
        haveRowIds = Set(snapshot?.haveRowIds ?? [])
        weekHaveRowIds = Set(snapshot?.weekHaveRowIds ?? [])
        takeoutCents = snapshot?.takeoutCents
        taste = snapshot?.taste ?? TasteProfile()
        firstDay = snapshot?.firstDay ?? .now
        SoundEffects.shared.isEnabled = soundsOn
        if snapshot?.firstDay == nil { save() }
        syncWidget()
    }

    /// Records a chosen swap; after the first one, offers the daily reminder once.
    /// "Swapped · Undo" on the list that opens after Swap it, and the swap it would take back.
    var swapToast: Toast?
    private var lastSwap: (originalId: String, swapId: String)?

    /// Takes back the last Swap it: removes the saving and closes the list.
    func undoLastSwap() {
        guard let swap = lastSwap else { return }
        ledger.remove(originalId: swap.originalId, swapId: swap.swapId, on: .now)
        if chosenMealId == swap.swapId {
            chosenMealId = nil
            currentMealId = nil
        }
        lastSwap = nil
        showList = false
    }

    /// Teaches "For you" something about a dish.
    func noteTaste(_ signal: TasteSignal, mealId: String) {
        guard let meal = meals.first(where: { $0.id == mealId }) else { return }
        taste.record(signal, for: meal)
    }

    func recordSwap(original: Meal, swap: Meal) {
        guard ledger.record(original: original, swap: swap, on: .now) else { return }
        taste.record(.swapped, for: swap)
        lastSwap = (original.id, swap.id)
        swapToast = Toast(message: "Swapped to \(swap.name.lowercased())", actionTitle: "Undo")
        if !reminderOffered {
            reminderOffered = true
            // The list sheet opens at the same moment; ask once it's closed so the alert isn't lost.
            pendingReminderOffer = true
        }
    }

    /// Picks the meal to shop for, keeping the original it was compared against, and slides the
    /// list up over the current screen, so the person never loses their place.
    func choose(_ mealId: String, comparedTo originalId: String) {
        // A different dinner starts with a clean list: rows are keyed by ingredient, so
        // yesterday's checked rice must not show up as already bought today.
        if mealId != chosenMealId {
            checkedRowIds = []
            haveRowIds = []
        }
        currentMealId = originalId
        chosenMealId = mealId
        showList = true
    }

    /// Dinner is done: tonight's list closes, so the list bar goes away until the next pick.
    func finishDinner(_ mealId: String) {
        guard mealId == chosenMealId else { return }
        noteTaste(.cooked, mealId: mealId)
        chosenMealId = nil
        currentMealId = nil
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

    /// "Removed … · Undo" after taking a dinner off this week, and the plan to restore.
    var weekToast: Toast?
    private var weekBeforeRemoval: WeekPlan?

    func removeFromWeek(_ meal: Meal) {
        weekBeforeRemoval = weekPlan
        withAnimation(.snappy) {
            weekPlan.remove(meal.id)
            weekToast = Toast(message: "Removed \(meal.name)", actionTitle: "Undo")
        }
    }

    func undoWeekRemoval() {
        guard let plan = weekBeforeRemoval else { return }
        withAnimation(.snappy) { weekPlan = plan }
        weekBeforeRemoval = nil
    }

    /// Adds a dinner to this week's plan. False if it's already there or the week is full.
    @discardableResult
    func addToWeek(_ mealId: String, replacing originalId: String) -> Bool {
        weekPlan.add(mealId, replacing: originalId)
    }

    func toggleWeekChecked(_ rowId: String) {
        if weekCheckedRowIds.contains(rowId) {
            weekCheckedRowIds.remove(rowId)
        } else {
            weekCheckedRowIds.insert(rowId)
        }
    }

    /// Marks a row "already at home" for tonight's list (or puts it back on the list).
    func toggleHave(_ rowId: String) {
        if haveRowIds.contains(rowId) { haveRowIds.remove(rowId) } else { haveRowIds.insert(rowId) }
    }

    func toggleWeekHave(_ rowId: String) {
        if weekHaveRowIds.contains(rowId) { weekHaveRowIds.remove(rowId) } else { weekHaveRowIds.insert(rowId) }
    }

    /// The swaps the daily pick walks through: those allowed by the person's goal, foods to skip and
    /// pantry that clearly pay off, cravings taken in turn. pick(on:) is that day's swap, on Tonight,
    /// the widget and the reminder.
    var dailyPairs: [SwapPair] {
        dailyRotation(swapPairs(meals, preferences: effectivePreferences, pantry: pantry))
    }

    func pick(on date: Date) -> SwapPair? {
        tonightsPair(dailyPairs, on: date, from: firstDay)
    }

    /// This week's swaps, one flag a day, and the savings counted in dinners.
    var swapWeek: [Bool] { swapDays(ledger, weekOf: .now) }
    var dinners: DinnerProgress {
        dinnerProgress(savedCents: ledger.summary(today: .now).totalSavedCents, dinnerCents: typicalDinnerCents(meals))
    }

    /// The month's savings receipt, from the person's own swaps.
    func monthReceiptNow() -> MonthReceipt {
        monthReceipt(ledger: ledger, meals: meals, month: .now)
    }

    /// Hands the widget what it needs (goal, skips, prices, this month's savings) and refreshes it.
    private func syncWidget() {
        let month = monthReceiptNow()
        SharedStore.write(WidgetSnapshot(
            preferences: effectivePreferences,
            userPrices: userPrices,
            savedThisMonthCents: month.totalSavedCents,
            swapsThisMonth: month.swapCount,
            pantry: pantry,
            firstDay: firstDay,
            priceRegion: priceRegion
        ))
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func save() {
        let snapshot = Snapshot(
            servings: servings,
            currentMealId: currentMealId,
            chosenMealId: chosenMealId,
            checkedRowIds: Array(checkedRowIds),
            savedMealIds: savedMealIds,
            ledger: ledger,
            reminderOffered: reminderOffered,
            preferences: preferences,
            userPrices: userPrices,
            weekPlan: weekPlan,
            weekCheckedRowIds: Array(weekCheckedRowIds),
            pantry: pantry,
            haveRowIds: Array(haveRowIds),
            weekHaveRowIds: Array(weekHaveRowIds),
            takeoutCents: takeoutCents,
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
