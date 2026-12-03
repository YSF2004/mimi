import SwiftUI
import Observation
import MimiCore

enum AppTab: Hashable {
    case tonight, browse, list, saved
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
    /// What swaps are ranked by, everywhere a swap is suggested.
    var goal: Goal { didSet { save() } }
    /// The meal being looked at: the "original" on the Compare screen.
    var currentMealId: String? { didSet { save() } }
    /// The meal picked on Compare; the grocery list is built from it.
    var chosenMealId: String? { didSet { save() } }
    var checkedRowIds: Set<String> { didSet { save() } }
    var savedMealIds: [String] { didSet { save() } }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey = "mimi.app-state.v1"

    private struct Snapshot: Codable {
        var servings: Int
        /// Optional so state saved before the goal picker existed still decodes.
        var goal: Goal?
        var currentMealId: String?
        var chosenMealId: String?
        var checkedRowIds: [String]
        var savedMealIds: [String]
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let snapshot = defaults.data(forKey: "mimi.app-state.v1")
            .flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) }
        servings = snapshot?.servings ?? 1
        goal = snapshot?.goal ?? .protein
        currentMealId = snapshot?.currentMealId
        chosenMealId = snapshot?.chosenMealId
        checkedRowIds = Set(snapshot?.checkedRowIds ?? [])
        savedMealIds = snapshot?.savedMealIds ?? []
    }

    /// The meal the grocery list is built from: the chosen one, else the one being looked at.
    var listMealId: String? { chosenMealId ?? currentMealId }

    func open(_ mealId: String) {
        updateKeepingChecksForSameList { currentMealId = mealId }
    }

    /// Picks the meal to shop for, keeping the original it was compared against, and opens the list.
    func choose(_ mealId: String, comparedTo originalId: String) {
        updateKeepingChecksForSameList {
            currentMealId = originalId
            chosenMealId = mealId
        }
        selectedTab = .list
    }

    /// Check marks belong to one list. Rows are keyed by ingredient, so a new meal's list
    /// would otherwise show items like "Cooked rice" already ticked from the last one.
    private func updateKeepingChecksForSameList(_ change: () -> Void) {
        let before = listMealId
        change()
        if listMealId != before, !checkedRowIds.isEmpty {
            checkedRowIds = []
        }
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
            goal: goal,
            currentMealId: currentMealId,
            chosenMealId: chosenMealId,
            checkedRowIds: Array(checkedRowIds),
            savedMealIds: savedMealIds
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
