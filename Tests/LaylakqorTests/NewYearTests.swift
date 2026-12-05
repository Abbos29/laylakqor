import XCTest
@testable import Laylakqor

final class NewYearTests: XCTestCase {
    func testTheGarlandHangsAcrossTheNewYear() {
        XCTAssertFalse(NewYear.isSeason(at: date(2026, 12, 24, 23, 59)))
        for day in [date(2026, 12, 25, 0), date(2026, 12, 31), date(2027, 1, 1), date(2027, 1, 2, 23, 59)] {
            XCTAssertTrue(NewYear.isSeason(at: day), "\(day)")
        }
        XCTAssertFalse(NewYear.isSeason(at: date(2027, 1, 3, 0)))
    }

    func testTheGarlandIsListedFromDecemberToMidJanuary() {
        XCTAssertFalse(NewYear.isListed(at: date(2026, 11, 30, 23, 59)))
        XCTAssertTrue(NewYear.isListed(at: date(2026, 12, 1, 0)))
        XCTAssertFalse(NewYear.garlandHangs(at: date(2026, 12, 1, 0), choice: nil))
        for day in [date(2026, 12, 25, 0), date(2027, 1, 2, 23, 59)] {
            XCTAssertTrue(NewYear.garlandHangs(at: day, choice: nil), "\(day)")
        }
        for day in [date(2027, 1, 3, 0), date(2027, 1, 14, 23, 59)] {
            XCTAssertTrue(NewYear.isListed(at: day), "\(day)")
            XCTAssertFalse(NewYear.garlandHangs(at: day, choice: nil), "\(day)")
        }
        XCTAssertFalse(NewYear.isListed(at: date(2027, 1, 15, 0)))
        XCTAssertFalse(NewYear.garlandHangs(at: date(2027, 1, 15, 0), choice: GarlandChoice(on: true, season: 2026)))
    }

    func testAChoiceLastsTheSeason() {
        let on = GarlandChoice(on: true, season: 2026)
        for day in [date(2026, 12, 10), date(2026, 12, 31), date(2027, 1, 14, 23)] {
            XCTAssertTrue(NewYear.garlandHangs(at: day, choice: on), "\(day)")
        }
        XCTAssertFalse(NewYear.garlandHangs(at: date(2027, 12, 10), choice: on))
        XCTAssertTrue(NewYear.garlandHangs(at: date(2027, 12, 25), choice: on))
        XCTAssertFalse(NewYear.garlandHangs(at: date(2026, 12, 31), choice: GarlandChoice(on: false, season: 2026)))
        XCTAssertEqual(NewYear.season(of: date(2027, 1, 5)), 2026)
        XCTAssertEqual(NewYear.season(of: date(2026, 12, 5)), 2026)
        XCTAssertNil(NewYear.season(of: date(2026, 6, 5)))
    }

    func testCountsTheLastTenSecondsAndGreets() {
        XCTAssertNil(NewYear.moment(at: date(2026, 12, 31, 23, 59, 49)))
        XCTAssertEqual(NewYear.moment(at: date(2026, 12, 31, 23, 59, 50)), .count(10))
        XCTAssertEqual(NewYear.moment(at: date(2026, 12, 31, 23, 59, 59)), .count(1))
        XCTAssertEqual(NewYear.moment(at: date(2027, 1, 1, 0, 0, 0)), .greeting)
        XCTAssertEqual(NewYear.moment(at: date(2027, 1, 1, 0, 0, 9)), .greeting)
        XCTAssertNil(NewYear.moment(at: date(2027, 1, 1, 0, 0, 10)))
    }

    func testOtherMidnightsPassQuietly() {
        XCTAssertNil(NewYear.moment(at: date(2026, 12, 30, 23, 59, 55)))
        XCTAssertNil(NewYear.moment(at: date(2026, 11, 30, 23, 59, 55)))
    }

    func testWatchesTheClockOnlyAroundMidnight() {
        XCTAssertFalse(NewYear.isNear(at: date(2026, 12, 31, 23, 58, 0)))
        XCTAssertTrue(NewYear.isNear(at: date(2026, 12, 31, 23, 58, 50)))
        XCTAssertTrue(NewYear.isNear(at: date(2027, 1, 1, 0, 0, 9)))
        XCTAssertFalse(NewYear.isNear(at: date(2027, 1, 1, 0, 0, 10)))
    }
}
