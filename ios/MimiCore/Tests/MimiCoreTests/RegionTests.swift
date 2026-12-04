import XCTest
@testable import MimiCore

final class RegionTests: XCTestCase {
    func testStatesMapToCensusRegions() {
        XCTAssertEqual(PriceRegion(stateCode: "ca"), .west)
        XCTAssertEqual(PriceRegion(stateCode: "TX"), .south)
        XCTAssertEqual(PriceRegion(stateCode: "NY"), .northeast)
        XCTAssertEqual(PriceRegion(stateCode: "OH"), .midwest)
        XCTAssertEqual(PriceRegion(stateCode: "DC"), .south)
        XCTAssertNil(PriceRegion(stateCode: "ON"))
        let all = PriceRegion.statesByRegion.values.reduce(0) { $0 + $1.count }
        XCTAssertEqual(all, 51, "50 states and DC, each in one region")
    }

    func testBLSPricesFollowTheRegionAndSayWhere() throws {
        let steak = try XCTUnwrap(Fixtures.meals.flatMap(\.ingredients).first { $0.name == "Sirloin steak" })
        let west = steak.priced(in: .west)
        let westDollars = try XCTUnwrap(USAveragePrices.Series.sirloinSteak.regional[.west])
        XCTAssertEqual(Double(west.priceCentsPerServing), Double(steak.priceCentsPerServing) * westDollars / USAveragePrices.Series.sirloinSteak.dollars, accuracy: 1)
        XCTAssertEqual(west.priceSource.region, .west)
        XCTAssertEqual(PriceRegion(blsSeriesId: "APU0400703613"), .west)
        XCTAssertNil(PriceRegion(blsSeriesId: "APU0000703613"))
    }

    func testAMissingRegionalSeriesKeepsTheUSAverage() throws {
        // BLS publishes no Northeast average for rice, so it stays the U.S. one.
        XCTAssertNil(USAveragePrices.Series.riceUncooked.regional[.northeast])
        let rice = try XCTUnwrap(Fixtures.meals.flatMap(\.ingredients).first { $0.name == "Cooked rice" })
        XCTAssertEqual(rice.priced(in: .northeast), rice)
    }

    func testCrowdPricesNeverReplaceBLS() {
        // Butter is priced from BLS; a regional Open Prices median for butter must not override it.
        for region in PriceRegion.allCases {
            for item in Fixtures.meals.flatMap(\.ingredients) where item.priceSource.isUSAverage {
                XCTAssertTrue(item.priced(in: region).priceSource.isUSAverage, "\(item.name) in \(region)")
            }
        }
    }

    func testYourPricesStayYours() {
        var prices = UserPrices()
        prices["Sirloin steak"] = UserPrice(cents: 1000, amount: 1, unit: .lb)
        let meals = applyingUserPrices(applyingRegion(Fixtures.meals, .west), prices)
        let steak = meals.flatMap(\.ingredients).first { $0.name == "Sirloin steak" }
        XCTAssertEqual(steak?.priceSource, .yours)
    }

    func testLabelsNameTheRegion() {
        let meals = applyingRegion(Fixtures.meals, .west)
        let steakMeal = meals.first { $0.ingredients.contains { $0.name == "Sirloin steak" } }!
        XCTAssertTrue(priceSourceLabel(steakMeal.ingredients).contains("West"), priceSourceLabel(steakMeal.ingredients))
        XCTAssertTrue(compactPriceSourceLabel([steakMeal]).contains("West"), compactPriceSourceLabel([steakMeal]))
        XCTAssertFalse(priceSourceLabel(Fixtures.meals.flatMap(\.ingredients)).contains("West"))
    }

    func testNoRegionChangesNothing() {
        XCTAssertEqual(applyingRegion(Fixtures.meals, nil), Fixtures.meals)
    }
}
