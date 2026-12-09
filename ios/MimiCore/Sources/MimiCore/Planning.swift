import Foundation

// MARK: Picks

/// Every meal Mimi may pick: allowed by the person's skips, keeping the PickPromise, best first
/// for their goal (cheapest, most protein, or quickest). Among close calls, meals that use more of
/// what's already at home come first.
public func pickableMeals(_ meals: [Meal], preferences: Preferences = .standard, pantry: Pantry = Pantry()) -> [Meal] {
    func primary(_ meal: Meal) -> Int {
        switch preferences.goal {
        case .budget: return -meal.priceCentsPerServing
        case .protein: return Int(meal.proteinG.rounded())
        case .speed: return -meal.timeMinutes
        }
    }
    /// "Close enough to call it a tie": 25¢, 5g of protein or 5 minutes.
    func band(_ value: Int) -> Int {
        let width = preferences.goal == .budget ? 25 : 5
        return Int((Double(value) / Double(width)).rounded(.down))
    }
    return preferences.filter(meals)
        .filter(PickPromise.holds(for:))
        .map { (meal: $0, home: pantryCoverage($0, pantry).have) }
        .sorted { a, b in
            let pa = primary(a.meal), pb = primary(b.meal)
            if band(pa) != band(pb) { return band(pa) > band(pb) }
            if a.home != b.home { return a.home > b.home }
            if pa != pb { return pa > pb }
            if a.meal.priceCentsPerServing != b.meal.priceCentsPerServing {
                return a.meal.priceCentsPerServing < b.meal.priceCentsPerServing
            }
            return a.meal.id < b.meal.id
        }
        .map(\.meal)
}

/// The order the daily pick walks through: every pick, taking the cravings in turn so two days in
/// a row never repeat one while there's a choice, each craving's best meal first. The featured meal
/// opens it when it's a pick, so everyone's first day starts on the same strong meal.
public func dailyRotation(_ picks: [Meal], featuredId: String? = Fixtures.featuredPickId) -> [Meal] {
    var groups: [Craving: [Meal]] = [:]
    var cravings: [Craving] = []
    for meal in picks {
        if groups[meal.craving] == nil { cravings.append(meal.craving) }
        groups[meal.craving, default: []].append(meal)
    }
    var result: [Meal] = []
    var round = 0
    while result.count < picks.count {
        for craving in cravings where round < groups[craving]!.count { result.append(groups[craving]![round]) }
        round += 1
    }
    if let i = result.firstIndex(where: { $0.id == featuredId }), i > 0 {
        result.insert(result.remove(at: i), at: 0)
    }
    return result
}

/// The meal for a given day. The app, the widget and the reminder all use this, so they always
/// agree. It moves one step a day through `rotation`, starting on its first meal on `start`.
public func todaysPick(_ rotation: [Meal], on date: Date, from start: Date? = nil, calendar: Calendar = .current) -> Meal? {
    guard !rotation.isEmpty else { return nil }
    return rotation[tonightsIndex(count: rotation.count, on: date, from: start, calendar: calendar)]
}

public func tonightsIndex(count: Int, on date: Date, from start: Date? = nil, calendar: Calendar = .current) -> Int {
    guard count > 0 else { return 0 }
    // Days since day zero in the person's calendar. Without a start, day zero is launch day (2026-12-01).
    let dayZero = start ?? calendar.date(from: DateComponents(year: 2026, month: 12, day: 1)) ?? date
    let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: dayZero), to: calendar.startOfDay(for: date)).day ?? 0
    return (days % count + count) % count
}

// MARK: This week

/// A dinner planned for the week: the meal to cook and the craving it replaces.
public struct WeekPick: Codable, Hashable, Identifiable, Sendable {
    public let originalId: String
    public let mealId: String
    public var id: String { mealId }

    public init(originalId: String, mealId: String) {
        self.originalId = originalId
        self.mealId = mealId
    }
}

/// Up to seven dinners for the week, shopped for on one combined list.
public struct WeekPlan: Codable, Hashable, Sendable {
    public static let maxDinners = 7
    public private(set) var picks: [WeekPick]

    public init(picks: [WeekPick] = []) {
        self.picks = Array(picks.prefix(Self.maxDinners))
    }

    public var isFull: Bool { picks.count >= Self.maxDinners }

    public func contains(_ mealId: String) -> Bool {
        picks.contains { $0.mealId == mealId }
    }

    /// Adds a dinner. Returns false if it's already planned or the week is full.
    @discardableResult
    public mutating func add(_ mealId: String, replacing originalId: String) -> Bool {
        guard !contains(mealId), !isFull else { return false }
        picks.append(WeekPick(originalId: originalId, mealId: mealId))
        return true
    }

    public mutating func remove(_ mealId: String) {
        picks.removeAll { $0.mealId == mealId }
    }

    public mutating func clear() {
        picks.removeAll()
    }
}

public struct WeekSummary: Hashable, Sendable {
    public let dinners: [Meal]
    /// One list for every dinner; shared ingredients are merged (one line of rice, not three).
    public let list: GroceryList
    /// What the original cravings would have cost, built the same way.
    public let originalTotalCents: Int
    public var savedCents: Int { max(0, originalTotalCents - list.totalCents) }
}

public func weekSummary(_ plan: WeekPlan, meals: [Meal], servings: Int) -> WeekSummary {
    let byId = Dictionary(meals.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    let dinners = plan.picks.compactMap { byId[$0.mealId] }
    let originals = plan.picks.compactMap { byId[$0.originalId] ?? byId[$0.mealId] }
    return WeekSummary(
        dinners: dinners,
        list: buildList(dinners, servings: servings),
        originalTotalCents: buildList(originals, servings: servings).totalCents
    )
}

// MARK: Monthly savings receipt

public struct MonthReceiptLine: Hashable, Sendable {
    public let date: Date
    public let original: Meal
    public let swap: Meal
    public let savedCents: Int
}

/// A month of swaps, ready to print as a shareable receipt.
public struct MonthReceipt: Hashable, Sendable {
    public let monthLabel: String
    public let lines: [MonthReceiptLine]
    public var swapCount: Int { lines.count }
    public var totalSavedCents: Int { lines.reduce(0) { $0 + $1.savedCents } }
    /// Average share of protein kept across the month's swaps, 0 when there are none.
    public let averageProteinKeptPct: Int
}

public func monthReceipt(
    ledger: SwapLedger, meals: [Meal], month: Date, calendar: Calendar = .current
) -> MonthReceipt {
    let byId = Dictionary(meals.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    let lines = ledger.entries
        .filter { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
        .compactMap { entry -> MonthReceiptLine? in
            guard let original = byId[entry.originalId], let swap = byId[entry.swapId] else { return nil }
            return MonthReceiptLine(date: entry.date, original: original, swap: swap, savedCents: entry.savedCents)
        }
        .sorted { $0.date < $1.date }
    let kept = lines.map { compareMeals($0.original, $0.swap).proteinRetainedPct }
    let formatter = DateFormatter()
    formatter.calendar = calendar
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "MMMM yyyy"
    return MonthReceipt(
        monthLabel: formatter.string(from: month),
        lines: lines,
        averageProteinKeptPct: kept.isEmpty ? 0 : Int((Double(kept.reduce(0, +)) / Double(kept.count)).rounded())
    )
}

// MARK: Widget snapshot

/// What the home-screen widget needs from the app, shared through an App Group.
public struct WidgetSnapshot: Codable, Hashable, Sendable {
    public var preferences: Preferences
    public var userPrices: UserPrices
    /// So the widget breaks close calls the same way the app does. Optional: older snapshots lack it.
    public var pantry: Pantry?
    /// The person's first day, where the daily rotation starts. Optional: older snapshots lack it.
    public var firstDay: Date?
    /// The region prices are for, so the widget's price matches the app's. Optional: older snapshots lack it.
    public var priceRegion: PriceRegion?

    public init(
        preferences: Preferences, userPrices: UserPrices,
        pantry: Pantry? = nil, firstDay: Date? = nil, priceRegion: PriceRegion? = nil
    ) {
        self.preferences = preferences
        self.userPrices = userPrices
        self.pantry = pantry
        self.firstDay = firstDay
        self.priceRegion = priceRegion
    }

    public static let empty = WidgetSnapshot(
        preferences: .standard, userPrices: UserPrices()
    )
}

public enum SharedStore {
    public static let appGroup = "group.com.ysf2004.mimi"
    static let key = "mimi.widget.v1"

    public static func read(_ defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) -> WidgetSnapshot {
        guard
            let data = defaults?.data(forKey: key),
            let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
        else { return .empty }
        return snapshot
    }

    public static func write(_ snapshot: WidgetSnapshot, to defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults?.set(data, forKey: key)
    }
}
