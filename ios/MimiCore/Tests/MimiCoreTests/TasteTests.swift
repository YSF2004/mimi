import XCTest
@testable import MimiCore

final class TasteTests: XCTestCase {
    private var feed: [SwapPair] { uniqueSwaps(swapPairs(Fixtures.meals)) }

    func testNoSignalsKeepsTheOrder() {
        XCTAssertEqual(personalized(feed, by: TasteProfile()).map(\.swap.id), feed.map(\.swap.id))
    }

    func testSavedCravingsMoveUpAndTodaysPickStaysFirst() {
        let pairs = feed
        let liked = pairs.last!
        var profile = TasteProfile()
        profile.record(.saved, for: liked.swap)
        profile.record(.swapped, for: liked.swap)
        let result = personalized(pairs, by: profile)
        XCTAssertEqual(result.first?.swap.id, pairs.first?.swap.id)
        XCTAssertEqual(result[1].swap.craving, liked.swap.craving)
        XCTAssertEqual(Set(result.map(\.swap.id)), Set(pairs.map(\.swap.id)), "reordering never drops a swap")
    }

    func testSkippedCravingsSinkButStay() {
        let pairs = feed
        let skipped = pairs[1]
        var profile = TasteProfile()
        for _ in 0..<4 { profile.record(.skipped, for: skipped.swap) }
        let result = personalized(pairs, by: profile)
        XCTAssertGreaterThan(result.firstIndex { $0.swap.id == skipped.swap.id }!, 1)
        XCTAssertEqual(result.count, pairs.count)
    }

    func testScoresAreBounded() {
        var profile = TasteProfile()
        for _ in 0..<100 { profile.record(.swapped, for: feed[0].swap) }
        XCTAssertLessThanOrEqual(profile.score(feed[0]), 22)
    }
}
