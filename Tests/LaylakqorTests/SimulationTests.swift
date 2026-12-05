import XCTest
@testable import Laylakqor

final class SimulationTests: XCTestCase {
    private func simulation(_ snowfall: Snowfall) -> SnowSimulation {
        SnowSimulation(width: 400, height: 300, snowfall: snowfall)
    }

    private func run(_ simulation: SnowSimulation, seconds: Float) {
        for _ in 0..<Int(seconds * 20) { _ = simulation.step(dt: 0.05, cursor: SIMD2(-10_000, -10_000)) }
    }

    /// The average height of the drift along the bottom of the screen.
    private func drift(_ simulation: SnowSimulation) -> Float {
        let capacity = simulation.columnCount
        let heights = UnsafeMutablePointer<Float>.allocate(capacity: capacity)
        defer { heights.deallocate() }
        guard let ground = simulation.writeLayers(into: heights, capacity: capacity).first else { return 0 }
        return (0..<ground.count).reduce(0) { $0 + heights[ground.offset + $1] } / Float(ground.count)
    }

    func testTheDriftShowsTheFocusWithoutAnySnowfall() {
        let snow = simulation(.off)
        snow.thaws = true
        snow.accumulates = false
        snow.focus = 0.5
        run(snow, seconds: 60)
        XCTAssertEqual(drift(snow), 20, accuracy: 4)
        snow.focus = 1
        run(snow, seconds: 60)
        XCTAssertEqual(drift(snow), 39, accuracy: 5)
    }

    func testHeavySnowDoesntOutrunTheFocus() {
        let snow = simulation(.heavy)
        snow.focus = 0.1
        run(snow, seconds: 300)
        XCTAssertEqual(drift(snow), 4, accuracy: 2)
    }

    func testASweptDriftCatchesUpWithinAMinute() {
        let snow = simulation(.off)
        snow.focus = 1
        run(snow, seconds: 60)
        snow.blowAway(direction: 1, calm: false)
        run(snow, seconds: 2.5)
        XCTAssertLessThan(drift(snow), 5)
        run(snow, seconds: 60)
        XCTAssertGreaterThan(drift(snow), 33)
    }

    func testTheDriftMeltsAfterTheFocus() {
        let snow = simulation(.off)
        snow.thaws = true
        snow.focus = 1
        run(snow, seconds: 60)
        snow.focus = nil
        run(snow, seconds: 60)
        XCTAssertLessThan(drift(snow), 20)
    }

    func testSnowFallsDuringTheFocusEvenTurnedOff() {
        let snow = simulation(.off)
        run(snow, seconds: 1)
        XCTAssertEqual(snow.spriteCount, 0)
        snow.focus = 0
        run(snow, seconds: 1)
        XCTAssertGreaterThan(snow.spriteCount, 0)
    }

    func testPetalsFallAtNavruz() {
        let snow = simulation(.steady)
        snow.mode = .navruz
        run(snow, seconds: 1)
        let sprites = UnsafeMutablePointer<Sprite>.allocate(capacity: snow.spriteCount)
        defer { sprites.deallocate() }
        let count = snow.writeSprites(into: sprites, capacity: snow.spriteCount)
        XCTAssertGreaterThan(count, 0)
        for i in 0..<count { XCTAssertNotEqual(sprites[i].leaf, 0) }
    }

    func testSwitchingModesClearsTheScreenFirst() {
        let snow = simulation(.steady)
        run(snow, seconds: 5)
        snow.switchMode(to: .navruz, direction: 1, calm: false)
        XCTAssertEqual(snow.mode, .snow)
        run(snow, seconds: 12)
        XCTAssertEqual(snow.mode, .navruz)
    }

    /// A snowman standing in heavy snow that doesn't melt.
    private func snowmanInHeavySnow() -> SnowSimulation {
        let snow = simulation(.heavy)
        snow.thaws = false
        snow.snowmanWanted = true
        run(snow, seconds: 120)
        return snow
    }

    func testASnowmanStandsInADeepDrift() {
        let snow = snowmanInHeavySnow()
        XCTAssertEqual(snow.snowman?.stage, .standing)
    }

    func testTheWindKnocksTheSnowmanOver() {
        let snow = snowmanInHeavySnow()
        snow.blowAway(direction: 1, calm: false)
        run(snow, seconds: 1)
        XCTAssertNotEqual(snow.snowman?.stage, .standing)
    }

    func testNoSnowmanAmongLeaves() {
        let snow = simulation(.heavy)
        snow.thaws = false
        snow.snowmanWanted = true
        snow.mode = .autumn
        run(snow, seconds: 120)
        XCTAssert(snow.snowman == nil || snow.snowman?.stage == .waiting)
    }

    func testAWindowHidesTheSnowman() {
        let snow = snowmanInHeavySnow()
        let body = snow.snowman!.bounds
        snow.windowFrames = [body + SIMD4(-10, -10, 10, 10)]
        run(snow, seconds: 2)
        XCTAssertEqual(snow.snowman?.stage, .hiding)
    }

    func testNoJoltWhenMotionIsReduced() {
        let snow = simulation(.steady)
        snow.calm = true
        snow.splat(at: SIMD2(200, 150), big: true)
        run(snow, seconds: 0.1)
        XCTAssertEqual(snow.shake, .zero)
    }

    /// The drift's smoothed heights along the bottom of the screen, a column every 2 points.
    private func columns(_ simulation: SnowSimulation) -> [Float] {
        let capacity = simulation.columnCount
        let heights = UnsafeMutablePointer<Float>.allocate(capacity: capacity)
        defer { heights.deallocate() }
        guard let ground = simulation.writeLayers(into: heights, capacity: capacity).first else { return [] }
        return (0..<ground.count).map { heights[ground.offset + $0] }
    }

    func testThePlowClearsTheGround() {
        let snow = simulation(.heavy)
        snow.thaws = false
        run(snow, seconds: 120)
        let before = snow.groundAverage
        XCTAssertGreaterThan(before, 8)
        snow.snowfall = .off
        snow.startPlow(direction: 1)
        XCTAssertTrue(snow.isPlowing)
        run(snow, seconds: 15)
        XCTAssertFalse(snow.isPlowing)
        XCTAssertLessThan(snow.groundAverage, before * 0.3)
    }

    func testThePlowPassesBehindTheSnowman() {
        let snow = snowmanInHeavySnow()
        snow.snowfall = .off
        // The middle of his footing: its edges are walls of snow, which may slump a little into the cleared drift.
        let x = snow.snowman!.x
        let under = (0..<200).filter { abs(Float($0) * 2 + 1 - x) < Snowman.width / 4 }
        let before = columns(snow)
        snow.startPlow(direction: 1)
        run(snow, seconds: 6)
        let after = columns(snow)
        // Untouched by the blade, which would leave a tenth: the drift there only settles a little toward the cleared path.
        for i in under { XCTAssertGreaterThan(after[i], before[i] * 0.5, "column \(i)") }
        XCTAssertEqual(snow.snowman?.stage, .standing)
    }

    func testResizingDuringAPassDoesntCrash() {
        let snow = simulation(.heavy)
        snow.thaws = false
        run(snow, seconds: 60)
        snow.startPlow(direction: 1)
        run(snow, seconds: 1)
        snow.resize(width: 700, height: 300)
        run(snow, seconds: 8)
        XCTAssertFalse(snow.isPlowing)
    }

    func testTurningTheSnowmanOffGivesHisSnowBack() {
        let snow = snowmanInHeavySnow()
        snow.snowfall = .off
        snow.windowFrames = [snow.snowman!.bounds + SIMD4(-10, -10, 10, 10)]
        run(snow, seconds: 2)
        let before = drift(snow) * 400 + snow.snowman!.taken
        snow.snowmanWanted = false
        run(snow, seconds: 4)
        XCTAssertNil(snow.snowman)
        XCTAssertEqual(drift(snow) * 400, before, accuracy: before * 0.05)
    }

    func testAGameBuildsASnowmanEvenWhenHeIsOff() {
        let snow = simulation(.steady)
        snow.snowmanWanted = false
        snow.playing = true
        snow.buildSnowman()
        run(snow, seconds: 4)
        XCTAssertEqual(snow.snowman?.stage, .standing)
    }

    func testGameSplatsAddNoSnow() {
        let snow = simulation(.off)
        snow.thaws = false
        let before = drift(snow)
        snow.splat(at: SIMD2(200, 150), big: true)
        snow.splat(at: SIMD2(100, 100), big: false)
        run(snow, seconds: 5)
        XCTAssertEqual(drift(snow), before, accuracy: 0.01)
    }
}
