import XCTest
@testable import Laylakqor

/// Keeps what the snowman throws about, instead of letting it fall.
final class Recorder: SnowEffects {
    var flung: Float = 0
    var splats: [Bool] = []
    func fling(_ area: Float, at position: SIMD2<Float>, velocity: SIMD2<Float>) { flung += area }
    func powder(at position: SIMD2<Float>, velocity: SIMD2<Float>) {}
    func splat(at point: SIMD2<Float>, big: Bool) { splats.append(big) }
}

/// A drift `height` points deep along the bottom of a screen 1512 points wide.
func drift(_ height: Float) -> SnowLayer {
    let layer = SnowLayer(origin: .zero, columns: 756, columnWidth: 2, depth: 40, opensAtEdges: false, phases: (0, 0))
    level(layer, height)
    return layer
}

func level(_ layer: SnowLayer, _ height: Float) {
    for i in 0..<layer.count { layer.set(i, height) }
}

func area(_ layer: SnowLayer) -> Float { layer.heights.reduce(0, +) * layer.columnWidth }

final class SnowmanTests: XCTestCase {
    private let effects = Recorder()

    private func world(_ ground: SnowLayer, focus: Bool = false, snowing: Bool = true, thaws: Bool = false, covered: Bool = false) -> Snowman.Surroundings {
        Snowman.Surroundings(ground: ground, cursor: nil, lastCursor: nil, covered: covered, focus: focus, snowing: snowing, thaws: thaws, screen: SIMD2(1512, 982))
    }

    private func run(_ snowman: Snowman, _ world: Snowman.Surroundings, seconds: Float, each: () -> Void = {}) {
        for _ in 0..<Int((seconds * 20).rounded()) {
            snowman.step(dt: 0.05, in: world, effects: effects)
            each()
        }
    }

    /// A snowman standing in a drift 20 points deep.
    private func standing() -> (Snowman, SnowLayer) {
        let ground = drift(20)
        let snowman = Snowman(x: 140)
        run(snowman, world(ground), seconds: 7)
        XCTAssertEqual(snowman.stage, .standing)
        return (snowman, ground)
    }

    /// The cursor goes through his middle, left to right, at `speed` points a second, in one step.
    private func sweep(_ snowman: Snowman, _ ground: SnowLayer, speed: Float) {
        let y = (snowman.bounds.y + snowman.bounds.w) / 2
        let half = speed * 0.05 / 2
        var through = world(ground)
        through.lastCursor = SIMD2(snowman.x - half, y)
        through.cursor = SIMD2(snowman.x + half, y)
        snowman.step(dt: 0.05, in: through, effects: effects)
    }

    func testHeIsBuiltOnlyOnDeepEnoughSnow() {
        let shallow = Snowman(x: 140)
        run(shallow, world(drift(7)), seconds: 10)
        XCTAssertEqual(shallow.stage, .waiting)

        let deep = Snowman(x: 140)
        run(deep, world(drift(9)), seconds: 7)
        XCTAssertEqual(deep.stage, .standing)
    }

    func testBuildingTakesSnowAndAddsNone() {
        let ground = drift(20)
        let total = area(ground)
        let snowman = Snowman(x: 140)
        run(snowman, world(ground), seconds: 7) {
            XCTAssertEqual(area(ground) + snowman.taken, total, accuracy: total * 0.005)
        }
        XCTAssertEqual(snowman.taken, Snowman.volume, accuracy: 1)
        snowman.knockOver(direction: 1, effects: effects)
        XCTAssertEqual(area(ground) + snowman.taken + effects.flung, total, accuracy: total * 0.005)
        XCTAssertEqual(snowman.stage, .waiting)
    }

    func testNoSnowmanIsBuiltDuringFocus() {
        let snowman = Snowman(x: 140)
        run(snowman, world(drift(20), focus: true), seconds: 10)
        XCTAssertEqual(snowman.stage, .waiting)
    }

    func testOnlyAQuickSweepPokesHim() {
        let (snowman, ground) = standing()
        sweep(snowman, ground, speed: 500)
        XCTAssertTrue(snowman.hatOn)
        sweep(snowman, ground, speed: 700)
        XCTAssertFalse(snowman.hatOn)
        run(snowman, world(ground), seconds: 3.5)
        XCTAssertTrue(snowman.hatOn)
    }

    func testThreePokesInHalfAMinuteMakeHimThrow() {
        let (snowman, ground) = standing()
        for gap: Float in [0, 10, 10] {
            run(snowman, world(ground), seconds: gap)
            sweep(snowman, ground, speed: 700)
        }
        run(snowman, world(ground), seconds: 2)
        XCTAssertEqual(effects.splats, [true])

        let (slow, slowGround) = standing()
        effects.splats = []
        for gap: Float in [0, 16, 15] {
            run(slow, world(slowGround), seconds: gap)
            sweep(slow, slowGround, speed: 700)
        }
        run(slow, world(slowGround), seconds: 2)
        XCTAssertEqual(effects.splats, [])

        let (twice, twiceGround) = standing()
        for gap: Float in [0, 5] {
            run(twice, world(twiceGround), seconds: gap)
            sweep(twice, twiceGround, speed: 700)
        }
        run(twice, world(twiceGround), seconds: 2)
        XCTAssertEqual(effects.splats, [])
    }

    func testHeHidesUnderAWindowAndComesBack() {
        let (snowman, ground) = standing()
        run(snowman, world(ground, covered: true), seconds: 2)
        XCTAssertLessThan(snowman.form, 0.05)
        XCTAssertEqual(snowman.taken, Snowman.volume, accuracy: 1)
        run(snowman, world(ground), seconds: 7)
        XCTAssertEqual(snowman.stage, .standing)
    }

    func testHeDoesntMeltWhileItSnows() {
        let (snowman, ground) = standing()
        level(ground, 0)
        run(snowman, world(ground, snowing: true, thaws: true), seconds: 120)
        XCTAssertEqual(snowman.stage, .standing)

        level(ground, 1)
        let before = area(ground)
        run(snowman, world(ground, snowing: false, thaws: true), seconds: 1)
        XCTAssertEqual(snowman.stage, .slumping)
        XCTAssertFalse(snowman.hatOn)
        run(snowman, world(ground, snowing: false, thaws: true), seconds: 600)
        XCTAssertEqual(snowman.stage, .waiting)
        XCTAssertEqual(area(ground) - before, Snowman.volume, accuracy: Snowman.volume * 0.01)
    }

    func testHeComesBackNoSoonerThanTwoMinutes() {
        let (snowman, ground) = standing()
        snowman.knockOver(direction: -1, effects: effects)
        level(ground, 20)
        run(snowman, world(ground), seconds: 119)
        XCTAssertEqual(snowman.stage, .waiting)
        run(snowman, world(ground), seconds: 8)
        XCTAssertEqual(snowman.stage, .standing)
    }

    func testHisSpotAvoidsTheDockAndPumpkins() {
        XCTAssertEqual(Snowman.spot(width: 1512, dock: .bottom, pumpkins: []), 140)
        XCTAssertEqual(Snowman.spot(width: 1512, dock: .left, pumpkins: []), 1372)
        XCTAssertEqual(Snowman.spot(width: 1512, dock: .right, pumpkins: []), 140)
        let pumpkin: ClosedRange<Float> = 129...171
        for width: Float in [1024, 1512, 3008] {
            for dock in [DockSide.bottom, .left, .right] {
                let x = Snowman.spot(width: width, dock: dock, pumpkins: [pumpkin])
                let body = (x - Snowman.width / 2)...(x + Snowman.width / 2)
                XCTAssertFalse(body.overlaps(pumpkin), "\(width) \(dock) \(x)")
                XCTAssertTrue((0...width).contains(x))
            }
        }
    }

    func testHeKeepsStillOnceSettled() {
        let (snowman, ground) = standing()
        run(snowman, world(ground), seconds: 3)
        XCTAssertFalse(snowman.isMoving)
        sweep(snowman, ground, speed: 700)
        XCTAssertTrue(snowman.isMoving)
    }

    /// The cursor first seen, or come over from another display, jumps: that is no swipe.
    func testAJumpingCursorDoesntPokeHim() {
        let (snowman, ground) = standing()
        let y = (snowman.bounds.y + snowman.bounds.w) / 2
        var jump = world(ground)
        jump.lastCursor = SIMD2(-10_000, y)
        jump.cursor = SIMD2(snowman.x + 300, y)
        snowman.step(dt: 0.05, in: jump, effects: effects)
        XCTAssertTrue(snowman.hatOn)
    }

    func testAHiddenSnowmanLetsTheScreenRest() {
        let (snowman, ground) = standing()
        run(snowman, world(ground, covered: true), seconds: 3)
        XCTAssertFalse(snowman.isMoving)
    }

    func testAHiddenSnowmanStillMelts() {
        let (snowman, ground) = standing()
        run(snowman, world(ground, covered: true), seconds: 2)
        level(ground, 1)
        let before = area(ground)
        run(snowman, world(ground, snowing: false, thaws: true, covered: true), seconds: 601)
        XCTAssertEqual(snowman.taken, 0)
        XCTAssertEqual(area(ground) - before, Snowman.volume, accuracy: Snowman.volume * 0.01)
    }

    func testALeaningSnowmanIsMissed() {
        let (snowman, ground) = standing()
        let middle = SIMD2((snowman.bounds.x + snowman.bounds.z) / 2, (snowman.bounds.y + snowman.bounds.w) / 2)
        snowman.lean(1)
        XCTAssertFalse(snowman.hit(at: middle))
        run(snowman, world(ground), seconds: 1.5)
        XCTAssertTrue(snowman.hit(at: middle))
    }
}
