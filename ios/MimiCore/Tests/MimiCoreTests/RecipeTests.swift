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
        let ids = Set(Fixtures.meals.map(\.id))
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

final class StepCueTests: XCTestCase {
    func testFindsTimesAndTemperatures() {
        let step = "Stir-fry the beef in a very hot oiled pan for 2-3 minutes, until browned and cooked to at least 145°F."
        XCTAssertEqual(stepCues(step), [.time("2–3 min"), .temperature("145°F")])
    }

    func testWordsAndShortUnits() {
        XCTAssertEqual(stepCues("Toss for a minute, then rest 30 seconds."), [.time("1 min"), .time("30 sec")])
        XCTAssertEqual(stepCues("Simmer for 1 hour."), [.time("1 hr")])
        XCTAssertEqual(stepCues("Cook the rice, or warm leftover rice."), [])
    }

    func testEveryStepParsesWithoutNoise() {
        for meal in Fixtures.meals {
            for step in meal.steps {
                for cue in stepCues(step) { XCTAssertFalse(cue.text.isEmpty, step) }
            }
        }
    }
}

final class StepHighlightTests: XCTestCase {
    private func words(_ step: String, _ terms: [String]) -> [String] {
        stepHighlightRanges(step, terms: terms).map { String(step[$0]) }
    }

    func testBeefCountsAsTheSteak() {
        let meal = Fixtures.meals.first { $0.ingredients.contains { $0.name == "Sirloin steak" } }!
        let terms = stepHighlightTerms(meal)
        XCTAssertTrue(terms.contains("beef"))
        XCTAssertEqual(words("Stir-fry the beef, then slice the steak.", terms), ["beef", "steak"])
    }

    func testWholeWordsAndPlurals() {
        XCTAssertEqual(words("Warm the tortillas and the rice, check the price.", ["tortilla", "rice"]), ["tortillas", "rice"])
        XCTAssertEqual(words("Add the ground beef, then more beef.", ["ground beef", "beef"]), ["ground beef", "beef"])
    }
}

final class CookModeLogicTests: XCTestCase {
    func testTimerLengths() {
        XCTAssertEqual(StepCue.time("2–3 min").seconds, 180)
        XCTAssertEqual(StepCue.time("30 sec").seconds, 30)
        XCTAssertEqual(StepCue.time("1 hr").seconds, 3600)
        XCTAssertNil(StepCue.temperature("145°F").seconds)
    }

    func testStepIngredients() {
        let meal = Fixtures.meals.first { $0.ingredients.contains { $0.name == "Sirloin steak" } }!
        let step = "Stir-fry the beef in a very hot oiled pan for 2–3 minutes."
        XCTAssertTrue(ingredientsMentioned(in: step, meal: meal).contains { $0.name == "Sirloin steak" })
        XCTAssertTrue(ingredientsMentioned(in: "Rest for a minute.", meal: meal).isEmpty)
    }
}
