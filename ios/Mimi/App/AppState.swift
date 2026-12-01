import SwiftUI
import Observation
import MimiCore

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
    /// The meal being looked at: the "original" on the Compare screen.
    var currentMealId: String? { didSet { save() } }
    /// The meal picked on Compare; the grocery list is built from it.
    var chosenMealId: String? { didSet { save() } }
    var checkedRowIds: Set<String> { didSet { save() } }
    var savedMealIds: [String] { didSet { save() } }
    /// Every swap the person chose, for the "saved so far" total and the streak.
    var ledger: SwapLedger { didSet { save() } }
    /// Whether we've already offered the daily reminder (offered once, after the first swap).
    var reminderOffered: Bool { didSet { save() } }
    /// Whether the person has seen (or used) the swipe hint on Tonight.
    var swipeHintSeen: Bool { didSet { save() } }
    /// Shows the one-time reminder offer; not persisted.
    var showReminderOffer = false
    /// Goal and foods to skip, set in onboarding. Nil until the person finishes it.
    var preferences: Preferences? { didSet { save() } }
    /// Interface sounds (receipt print, stamp, tick, pop). On by default; the silent switch still wins.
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
    var userPrices: UserPrices { didSet { save() } }

    var effectivePreferences: Preferences { preferences ?? .standard }

    /// Every meal, priced with the person's own prices where they've set one.
    var meals: [Meal] { applyingUserPrices(Fixtures.meals, userPrices) }

    /// Changes whenever a price is edited, so screens know to reload.
    var pricesVersion: Int { userPrices.hashValue }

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
        var soundsOn: Bool?
        var swipeHintSeen: Bool?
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
        soundsOn = snapshot?.soundsOn ?? true
        swipeHintSeen = snapshot?.swipeHintSeen ?? false
        SoundEffects.shared.isEnabled = soundsOn
    }

    /// Records a chosen swap; after the first one, offers the daily reminder once.
    func recordSwap(original: Meal, swap: Meal) {
        guard ledger.record(original: original, swap: swap, on: .now) else { return }
        if !reminderOffered {
            reminderOffered = true
            showReminderOffer = true
        }
    }

    func open(_ mealId: String) {
        currentMealId = mealId
    }

    /// Picks the meal to shop for, keeping the original it was compared against, and slides the
    /// list up over the current screen, so the person never loses their place.
    func choose(_ mealId: String, comparedTo originalId: String) {
        currentMealId = originalId
        chosenMealId = mealId
        showList = true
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
        } else {
            savedMealIds.append(mealId)
        }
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
            soundsOn: soundsOn,
            swipeHintSeen: swipeHintSeen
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
