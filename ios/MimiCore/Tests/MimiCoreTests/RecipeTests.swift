import XCTest
@testable import MimiCore

final class RecipeTests: XCTestCase {
    func testEveryMealHasFourToSixSteps() {
        for meal in Fixtures.meals {
            XCTAssertTrue((4...6).contains(meal.steps.count), "\(meal.name) has \(meal.steps.count) steps")
            for step in meal.steps {
                XCTAssertFalse(step.trimmingCharacters(in: .whitespaces).isEmpty, meal.name)
                XCTAssertTrue(step.hasSuffix("."), "\(meal.name): \"\(step)\" should be a full sentence")
            }
        }
    }

    func testNoStepsForMealsThatDoNotExist() {
        let ids = Set((Fixtures.meals + Fixtures.awaitingPhotos).map(\.id))
        XCTAssertEqual(Set(RecipeSteps.byMealId.keys).subtracting(ids), [])
    }

    func testMeatAndFishStepsSayWhenItIsDone() {
        let needsDoneness = ["chicken", "turkey", "beef", "steak", "pork", "salmon", "shrimp"]
        for meal in Fixtures.meals {
            let cooksMeat = meal.ingredients.contains { item in
                let name = item.name.lowercased()
                return needsDoneness.contains { name.contains($0) } && !name.contains("broth")
            }
            guard cooksMeat else { continue }
            let text = meal.steps.joined(separator: " ").lowercased()
            let saysDone = text.contains("°f") || text.contains("opaque") || text.contains("no pink") || text.contains("cooked through")
            XCTAssertTrue(saysDone, "\(meal.name) should say how to tell it's cooked")
        }
    }
}
