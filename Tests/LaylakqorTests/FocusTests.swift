import XCTest
@testable import Laylakqor

final class FocusTests: XCTestCase {
    private let start = date(2026, 12, 5)
    private var focus: Focus { Focus(start: start) }

    func testProgressRunsFromStartToEnd() {
        XCTAssertEqual(focus.progress(at: start), 0)
        XCTAssertEqual(focus.progress(at: start + 750), 0.5)
        XCTAssertEqual(focus.progress(at: start + 1500), 1)
    }

    func testProgressStaysInRangeWhenTheMacSleptOrTheClockMoved() {
        XCTAssertEqual(focus.progress(at: start + 9000), 1)
        XCTAssertEqual(focus.progress(at: start - 60), 0)
        XCTAssertEqual(focus.minutesLeft(at: start - 60), 25)
    }

    func testCountsStartedMinutes() {
        XCTAssertEqual(focus.minutesLeft(at: start), 25)
        XCTAssertEqual(focus.minutesLeft(at: start + 750), 13)
        XCTAssertEqual(focus.minutesLeft(at: start + 1499), 1)
        XCTAssertEqual(focus.minutesLeft(at: start + 1500), 0)
    }

    func testIsOverAfter25Minutes() {
        XCTAssertFalse(focus.isOver(at: start + 1499))
        XCTAssertTrue(focus.isOver(at: start + 1500))
    }

    func testGoesOnWhenTheClockIsSetBack() {
        var focus = focus
        focus.follow(start + 600)
        focus.follow(start - 6600)
        XCTAssertEqual(focus.progress(at: start - 6600), 0.4)
        XCTAssertEqual(focus.minutesLeft(at: start - 6540), 14)
    }
}
