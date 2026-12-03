import Foundation

/// A source of meal and price data. `LocalMealRepository` serves the bundled
/// fixtures; a repository backed by a real pricing API can implement this same
/// protocol later without any screen changing.
public protocol MealRepository: Sendable {
    func all() async throws -> [Meal]
    func meal(id: String) async throws -> Meal?
    func featured() async throws -> Meal?
    func bestSwap(for meal: Meal, goal: Goal) async throws -> Meal?
}

public struct LocalMealRepository: MealRepository {
    private let meals: [Meal]
    private let latency: Duration

    /// `latency` simulates a network round trip (e.g. for previews); bundled data needs none.
    public init(meals: [Meal] = Fixtures.meals, latency: Duration = .zero) {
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

    public func bestSwap(for meal: Meal, goal: Goal = .protein) async throws -> Meal? {
        try await wait()
        return rankSwaps(for: meal, among: meals, goal: goal)
    }
}
