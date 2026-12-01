import Foundation

/// A source of meal and price data. `LocalMealRepository` serves the bundled
/// fixtures; a repository backed by a real pricing API can implement this same
/// protocol later without any screen changing.
public protocol MealRepository: Sendable {
    func all() async throws -> [Meal]
    func meal(id: String) async throws -> Meal?
    func featured() async throws -> Meal?
    func bestSwap(for meal: Meal, preferences: Preferences, pantry: Pantry) async throws -> Meal?
}

extension MealRepository {
    public func bestSwap(for meal: Meal, preferences: Preferences) async throws -> Meal? {
        try await bestSwap(for: meal, preferences: preferences, pantry: Pantry())
    }
}

public struct LocalMealRepository: MealRepository {
    private let meals: [Meal]
    private let latency: Duration

    public init(meals: [Meal] = Fixtures.meals, latency: Duration = .milliseconds(220)) {
        self.meals = meals
        self.latency = latency
    }

    private func wait() async throws {
        if latency > .zero { try await Task.sleep(for: latency) }
    }

    public func all() async throws -> [Meal] {
        try await wait()
        return meals
    }

    public func meal(id: String) async throws -> Meal? {
        try await wait()
        return meals.first { $0.id == id }
    }

    public func featured() async throws -> Meal? {
        try await wait()
        return meals.first { $0.id == Fixtures.featuredMealId }
    }

    public func bestSwap(
        for meal: Meal, preferences: Preferences = .standard, pantry: Pantry = Pantry()
    ) async throws -> Meal? {
        try await wait()
        return rankSwaps(for: meal, among: preferences.filter(meals), goal: preferences.goal, pantry: pantry)
    }
}
