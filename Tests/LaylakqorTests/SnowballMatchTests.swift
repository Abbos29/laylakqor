import XCTest
@testable import Laylakqor

final class SnowballMatchTests: XCTestCase {
    private let start: TimeInterval = 1000

    func testARoundLastsAMinute() {
        let match = SnowballMatch(start: start)
        XCTAssertEqual(match.timeLeft(at: start), 60)
        XCTAssertEqual(match.timeLeft(at: start + 60), 0)
        XCTAssertEqual(match.timeLeft(at: start + 90), 0)
        XCTAssertFalse(match.isOver(at: start + 59.9))
        XCTAssertTrue(match.isOver(at: start + 60))
        // The clock jumped while the Mac slept.
        XCTAssertTrue(match.isOver(at: start + 600))
        XCTAssertEqual(match.progress(at: start + 30), 0.5, accuracy: 1e-9)
    }

    func testEscapeEndsItEarly() {
        var match = SnowballMatch(start: start)
        match.end(at: start + 10)
        XCTAssertTrue(match.isOver(at: start + 10))
        XCTAssertTrue(match.isOver(at: start + 11))
    }

    func testAtMostFourThrowsASecond() {
        var match = SnowballMatch(start: start)
        for k in 0..<4 { XCTAssertTrue(match.mayThrow(at: start + 1 + Double(k) * 0.1)) }
        XCTAssertFalse(match.mayThrow(at: start + 1.5))
        XCTAssertTrue(match.mayThrow(at: start + 2.1))
    }

    func testScoring() {
        var match = SnowballMatch(start: start)
        match.scorePlayer(at: start + 5)
        XCTAssertEqual(match.player, 1)
        XCTAssertTrue(match.opponentLanded(at: SIMD2(100, 100), cursor: SIMD2(159, 100), time: start + 6))
        XCTAssertFalse(match.opponentLanded(at: SIMD2(100, 100), cursor: SIMD2(161, 100), time: start + 7))
        XCTAssertEqual(match.opponent, 1)
        match.scorePlayer(at: start + 61)
        XCTAssertFalse(match.opponentLanded(at: SIMD2(100, 100), cursor: SIMD2(100, 100), time: start + 62))
        XCTAssertEqual(match.player, 1)
        XCTAssertEqual(match.opponent, 1)
    }

    func testOutcome() {
        var won = SnowballMatch(start: start)
        for k in 0..<3 { won.scorePlayer(at: start + Double(k)) }
        _ = won.opponentLanded(at: .zero, cursor: .zero, time: start + 4)
        XCTAssertEqual(won.outcome, .won)

        var lost = SnowballMatch(start: start)
        won.scorePlayer(at: start)
        for k in 0..<3 { _ = lost.opponentLanded(at: .zero, cursor: .zero, time: start + Double(k)) }
        lost.scorePlayer(at: start + 5)
        XCTAssertEqual(lost.outcome, .lost)

        var draw = SnowballMatch(start: start)
        for k in 0..<2 {
            draw.scorePlayer(at: start + Double(k))
            _ = draw.opponentLanded(at: .zero, cursor: .zero, time: start + Double(k))
        }
        XCTAssertEqual(draw.outcome, .draw)
    }

    func testTheSnowmanGetsQuicker() {
        XCTAssertEqual(SnowballMatch.opponentGap(progress: 0, pick: { $0.lowerBound }), 1.2, accuracy: 1e-9)
        XCTAssertEqual(SnowballMatch.opponentGap(progress: 0, pick: { $0.upperBound }), 2.8, accuracy: 1e-9)
        XCTAssertEqual(SnowballMatch.opponentGap(progress: 1, pick: { $0.upperBound }), 1.8, accuracy: 1e-9)
        XCTAssertEqual(SnowballMatch.dodgeChance(progress: 0), 0.2, accuracy: 1e-9)
        XCTAssertEqual(SnowballMatch.dodgeChance(progress: 1), 0.4, accuracy: 1e-9)
    }
}
