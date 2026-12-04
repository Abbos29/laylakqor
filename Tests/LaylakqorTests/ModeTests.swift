import XCTest
@testable import Laylakqor

final class ModeTests: XCTestCase {
    func testNavruzComesByItselfAndLeaves() {
        let choice = ModeChoice(chosen: .autumn)
        XCTAssertEqual(choice.mode(at: date(2027, 3, 19, 23, 59)), .autumn)
        XCTAssertEqual(choice.mode(at: date(2027, 3, 20, 0)), .navruz)
        XCTAssertEqual(choice.mode(at: date(2027, 3, 23, 23, 59)), .navruz)
        XCTAssertEqual(choice.mode(at: date(2027, 3, 24, 0)), .autumn)
    }

    func testAnotherModeChosenAtNavruzStaysUntilNextYear() {
        var choice = ModeChoice(chosen: .autumn)
        choice.pick(.snow, at: date(2027, 3, 21))
        XCTAssertEqual(choice.mode(at: date(2027, 3, 21)), .snow)
        XCTAssertEqual(choice.mode(at: date(2027, 3, 24)), .snow)
        XCTAssertEqual(choice.mode(at: date(2028, 3, 21)), .navruz)
    }

    func testNavruzChosenBackDuringTheHolidayIsNotKeptAfterIt() {
        var choice = ModeChoice(chosen: .snow)
        choice.pick(.autumn, at: date(2027, 3, 21))
        choice.pick(.navruz, at: date(2027, 3, 22))
        XCTAssertEqual(choice.mode(at: date(2027, 3, 22)), .navruz)
        XCTAssertEqual(choice.mode(at: date(2027, 3, 25)), .autumn)
    }

    func testNavruzCanBeChosenAnyDay() {
        var choice = ModeChoice(chosen: .snow)
        choice.pick(.navruz, at: date(2026, 12, 5))
        XCTAssertEqual(choice.mode(at: date(2026, 12, 5)), .navruz)
    }
}
