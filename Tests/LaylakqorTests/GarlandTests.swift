import XCTest
@testable import Laylakqor

final class GarlandTests: XCTestCase {
    private let degree = Double.pi / 180

    /// Six bulbs 35 points apart, their caps 30 points up the strip; each glass hangs 6 points below its cap.
    private func garland() -> GarlandPhysics {
        GarlandPhysics(caps: (0..<6).map { CGPoint(x: 20 + 35 * CGFloat($0), y: 30) })
    }

    private func run(_ garland: inout GarlandPhysics, seconds: Double, each: (GarlandPhysics) -> Void = { _ in }) {
        for _ in 0..<Int(seconds * 60) {
            garland.step(dt: 1.0 / 60)
            each(garland)
        }
    }

    func testASwingDiesAwayWithinFiveSeconds() {
        var g = garland()
        g.knock(2, speed: 2000, direction: 1)
        run(&g, seconds: 5) { g in
            for angle in g.angles { XCTAssertLessThanOrEqual(abs(angle), GarlandPhysics.maxAngle + 1e-9) }
        }
        XCTAssertLessThan(abs(g.angles[2]), 2 * degree)
    }

    func testABulbSwingsTheWayTheCursorWent() {
        var right = garland()
        _ = right.move(from: CGPoint(x: 35, y: 24), to: CGPoint(x: 75, y: 24), dt: 0.02, at: 0)
        run(&right, seconds: 0.1)
        XCTAssertGreaterThan(right.angles[1], 0)

        var left = garland()
        _ = left.move(from: CGPoint(x: 75, y: 24), to: CGPoint(x: 35, y: 24), dt: 0.02, at: 0)
        run(&left, seconds: 0.1)
        XCTAssertLessThan(left.angles[1], 0)
    }

    func testNeighboursSwingLess() {
        var g = garland()
        g.knock(2, speed: 2000, direction: 1)
        var most = [Double](repeating: 0, count: 6)
        run(&g, seconds: 1) { g in
            for k in 0..<6 { most[k] = max(most[k], abs(g.angles[k])) }
        }
        XCTAssertLessThan(most[3], most[2])
        XCTAssertLessThan(most[4], most[3])
        XCTAssertGreaterThan(most[4], 0)
    }

    func testOnlyASidewaysSweepRings() {
        var slow = garland()
        let gentle = slow.move(from: CGPoint(x: 40, y: 24), to: CGPoint(x: 46, y: 24), dt: 0.02, at: 0)
        XCTAssertEqual(gentle.map(\.bulb), [1])
        XCTAssertEqual(gentle.map(\.chimes), [false])

        var vertical = garland()
        let up = vertical.move(from: CGPoint(x: 55, y: 60), to: CGPoint(x: 55, y: 0), dt: 0.06, at: 0)
        XCTAssertEqual(up.map(\.bulb), [1])
        XCTAssertEqual(up.map(\.chimes), [false])

        var sideways = garland()
        let swipe = sideways.move(from: CGPoint(x: 40, y: 24), to: CGPoint(x: 70, y: 24), dt: 0.03, at: 0)
        XCTAssertEqual(swipe.map(\.bulb), [1])
        XCTAssertEqual(swipe.map(\.chimes), [true])

        // Steeply down across two bulbs one after the other: the second makes it a sweep.
        var steep = garland()
        let first = steep.move(from: CGPoint(x: 50, y: 50), to: CGPoint(x: 58, y: 26), dt: 0.0253, at: 0)
        let second = steep.move(from: CGPoint(x: 85, y: 50), to: CGPoint(x: 93, y: 26), dt: 0.0253, at: 0.2)
        XCTAssertEqual(first.map(\.chimes), [false])
        XCTAssertEqual(second.map(\.bulb), [2])
        XCTAssertEqual(second.map(\.chimes), [true])
    }

    func testABulbRingsAtMostEverySeventhOfASecond() {
        var g = garland()
        XCTAssertEqual(g.move(from: CGPoint(x: 0, y: 24), to: CGPoint(x: 40, y: 24), dt: 0.04, at: 0).map(\.chimes), [true])
        XCTAssertEqual(g.move(from: CGPoint(x: 40, y: 24), to: CGPoint(x: 0, y: 24), dt: 0.04, at: 0.1).map(\.chimes), [false])

        var later = garland()
        XCTAssertEqual(later.move(from: CGPoint(x: 0, y: 24), to: CGPoint(x: 40, y: 24), dt: 0.04, at: 0).map(\.chimes), [true])
        XCTAssertEqual(later.move(from: CGPoint(x: 40, y: 24), to: CGPoint(x: 0, y: 24), dt: 0.04, at: 0.2).map(\.chimes), [true])
    }

    func testNotesClimbThePentatonicScale() {
        XCTAssertEqual(GarlandPhysics.note(0), 1046.5, accuracy: 0.1)
        XCTAssertEqual(GarlandPhysics.note(1), 1174.66, accuracy: 0.1)
        XCTAssertEqual(GarlandPhysics.note(5), 2093.0, accuracy: 0.1)
        for k in 1..<10 { XCTAssertGreaterThan(GarlandPhysics.note(k), GarlandPhysics.note(k - 1)) }
        XCTAssertEqual(GarlandPhysics.note(10), GarlandPhysics.note(0))
    }

    func testAStillGarlandIsStill() {
        var g = garland()
        XCTAssertTrue(g.isStill)
        g.knock(3, speed: 1500, direction: -1)
        XCTAssertFalse(g.isStill)
        run(&g, seconds: 8)
        XCTAssertTrue(g.isStill)
    }

    func testItHangsStillWithinFiveSeconds() {
        var g = garland()
        g.knock(2, speed: 2000, direction: 1)
        run(&g, seconds: 5)
        XCTAssertTrue(g.isStill)
    }

    func testADraggedWindowDoesntRingTheBulbs() {
        var g = garland()
        let touches = g.move(from: CGPoint(x: 40, y: 24), to: CGPoint(x: 70, y: 24), dt: 0.03, at: 0, rings: false)
        XCTAssertEqual(touches.map(\.chimes), [false])
        run(&g, seconds: 0.1)
        XCTAssertGreaterThan(g.angles[1], 0)
    }
}
