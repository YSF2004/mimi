import XCTest
@testable import MimiCore

final class TasteTests: XCTestCase {
    private var feed: [Meal] { dailyRotation(pickableMeals(Fixtures.meals)) }

    func testNoSignalsKeepsTheOrder() {
        XCTAssertEqual(personalized(feed, by: TasteProfile()).map(\.id), feed.map(\.id))
    }

    func testSavedCravingsMoveUpAndTodaysPickStaysFirst() {
        let pairs = feed
        let liked = pairs.last!
        var profile = TasteProfile()
        profile.record(.saved, for: liked)
        profile.record(.swapped, for: liked)
        let result = personalized(pairs, by: profile)
        XCTAssertEqual(result.first?.id, pairs.first?.id)
        XCTAssertEqual(result[1].craving, liked.craving)
        XCTAssertEqual(Set(result.map(\.id)), Set(pairs.map(\.id)), "reordering never drops a meal")
    }

    func testSkippedCravingsSinkButStay() {
        let pairs = feed
        let skipped = pairs[1]
        var profile = TasteProfile()
        for _ in 0..<4 { profile.record(.skipped, for: skipped) }
        let result = personalized(pairs, by: profile)
        XCTAssertGreaterThan(result.firstIndex { $0.id == skipped.id }!, 1)
        XCTAssertEqual(result.count, pairs.count)
    }

    func testScoresAreBounded() {
        var profile = TasteProfile()
        for _ in 0..<100 { profile.record(.swapped, for: feed[0]) }
        XCTAssertLessThanOrEqual(profile.score(feed[0]), 22)
    }
}
