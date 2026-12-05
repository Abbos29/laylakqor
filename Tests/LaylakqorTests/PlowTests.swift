import XCTest
@testable import Laylakqor

final class PlowTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testTheScheduleWaitsThirtyToFortyMinutes() {
        let early = PlowSchedule(from: now, pick: { $0.lowerBound })
        XCTAssertEqual(early.due, now + 1800)
        XCTAssertEqual(PlowSchedule(from: now, pick: { $0.upperBound }).due, now + 2400)
        XCTAssertFalse(early.isDue(at: now + 1799, drift: 20))
        XCTAssertTrue(early.isDue(at: now + 1800, drift: 20))
        XCTAssertFalse(early.isDue(at: now + 1800, drift: 8))
        XCTAssertTrue(early.isDue(at: now + 1800, drift: 8.1))
        var passing = PlowSchedule(from: now)
        passing.passed(at: now + 5000)
        XCTAssertGreaterThanOrEqual(passing.due, now + 6800)
        XCTAssertLessThanOrEqual(passing.due, now + 7400)
    }

    func testAPreviewIntervalWins() {
        var preview = PlowSchedule(from: now, every: 20)
        XCTAssertEqual(preview.due, now + 20)
        preview.passed(at: now + 30)
        XCTAssertEqual(preview.due, now + 50)
    }

    /// Runs the plow until it has left the screen; returns how long that took.
    @discardableResult
    private func pass(_ plow: Plow, over ground: SnowLayer, spare: ClosedRange<Float>? = nil, effects: Recorder) -> Float {
        var time: Float = 0
        while plow.step(dt: 1.0 / 60, ground: ground, spare: spare, effects: effects) {
            time += 1.0 / 60
            if time > 60 { break }
        }
        return time
    }

    func testThePlowLeavesATenthBehind() {
        let ground = drift(12)
        pass(Plow(direction: 1, screenWidth: 1512), over: ground, effects: Recorder())
        for i in 0..<ground.count where (40...1470).contains(ground.centerX(i)) {
            XCTAssertEqual(ground.heights[i], 1.2, accuracy: 0.3, "column \(i)")
        }
    }

    func testNoSnowIsLostButWhatLeavesTheScreen() {
        let ground = drift(12)
        let total = area(ground)
        let effects = Recorder()
        let plow = Plow(direction: -1, screenWidth: 1512)
        pass(plow, over: ground, effects: effects)
        XCTAssertGreaterThan(plow.removed, 0)
        XCTAssertEqual(area(ground) + effects.flung + plow.removed + plow.carried, total, accuracy: total * 0.005)
    }

    func testItSparesTheSnowmansFooting() {
        let ground = drift(12)
        pass(Plow(direction: 1, screenWidth: 1512), over: ground, spare: 100...160, effects: Recorder())
        for i in 0..<ground.count where (100...160).contains(ground.centerX(i)) {
            XCTAssertEqual(ground.heights[i], 12, accuracy: 0.01, "column \(i)")
        }
    }

    func testItCrossesAScreenInAboutTenSeconds() {
        let time = pass(Plow(direction: 1, screenWidth: 1512), over: drift(12), effects: Recorder())
        XCTAssertEqual(time, (1512 + Plow.length) / Plow.speed, accuracy: 0.5)
    }

    func testALongPauseDoesntTeleportThePlow() {
        let plow = Plow(direction: 1, screenWidth: 1512)
        let before = plow.front
        _ = plow.step(dt: 10, ground: drift(12), spare: nil, effects: Recorder())
        XCTAssertLessThanOrEqual(plow.front - before, Plow.speed * 0.1 + 0.001)
    }

    func testTheFocusEndsWithThePlowOnlyWhenFinished() {
        XCTAssertEqual(FocusEnd.sweep(completed: true, plowOn: true, mode: .snow), .plow)
        XCTAssertEqual(FocusEnd.sweep(completed: false, plowOn: true, mode: .snow), .wind)
        XCTAssertEqual(FocusEnd.sweep(completed: true, plowOn: false, mode: .snow), .wind)
        XCTAssertEqual(FocusEnd.sweep(completed: true, plowOn: true, mode: .autumn), .wind)
    }
}
