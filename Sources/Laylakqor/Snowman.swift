import simd

/// The snowman in the corner of the screen. He is made of the drift's own snow and gives it back when he goes; he keeps
/// an eye on the cursor, waves when it comes near, loses his doppi to a quick swipe and, poked three times in half a
/// minute, throws a snowball at the screen.
final class Snowman {
    static let height: Float = 85
    static let width: Float = 48
    /// How deep, on average, the drift around him must be before he is built.
    static let threshold: Float = 8
    /// How far either side he takes his snow from.
    static let reach: Float = 250
    /// The snow in him, in square points.
    static let volume: Float = 1700
    static let riseTime: Float = 6
    static let quickRise: Float = 3
    static let rebuildDelay: Float = 120
    static let pokeSpeed: Float = 600
    static let pokeWindow: Float = 30
    static let waveGap: Float = 4
    /// How deep his lowest ball sits in the drift.
    static let sink: Float = 10
    static let slumpTime: Float = 600
    static let hideTime: Float = 1
    /// How long his doppi lies before he puts it back on, and how long that takes.
    static let hatRest: Float = 2
    static let hatReturn: Float = 0.5

    enum Stage: Equatable {
        case waiting, rising, standing, hiding, slumping
    }

    enum Hat: Equatable {
        case onHead
        case flying(position: SIMD2<Float>, angle: Float)
        case lying(position: SIMD2<Float>)
        /// Back from where it lay, `progress` from 0 to 1.
        case returning(from: SIMD2<Float>, progress: Float)
    }

    struct Surroundings {
        var ground: SnowLayer
        var cursor: SIMD2<Float>?
        var lastCursor: SIMD2<Float>?
        /// A window or the Dock is in front of where he stands.
        var covered: Bool
        var focus: Bool
        var snowing: Bool
        var thaws: Bool
        /// The screen's width and height, for where his snowball strikes.
        var screen: SIMD2<Float>
    }

    let x: Float
    private(set) var stage = Stage.waiting
    /// How far he is built, from 0 to 1, bottom up.
    private(set) var form: Float = 0
    /// The snow he holds.
    private(set) var taken: Float = 0
    private(set) var hat = Hat.onHead
    /// How far he leans, in radians, rocking back after a knock.
    private(set) var wobble: Float = 0
    /// His arm up in a wave, from 0 to 1.
    private(set) var wave: Float = 0
    /// The to and fro of his arm while it waves, from -1 to 1.
    private(set) var waveSwing: Float = 0
    /// Toward the cursor from his head, at most 1 long.
    private(set) var gaze = SIMD2<Float>(0, 0)
    /// How high he jumps for joy, in points.
    private(set) var hop: Float = 0
    /// Where his lowest ball rests.
    private(set) var base: Float = 0

    private var clock: Float = 0
    private var brokenAt: Float = -.infinity
    private var riseRate: Float = 1 / Snowman.riseTime
    private var spin: Float = 0
    private var hatVelocity = SIMD2<Float>(0, 0)
    private var hatSpin: Float = 0
    private var hatChangedAt: Float = 0
    private var pokes: [Float] = []
    private var wavedAt: Float = -.infinity
    private var throwAt: Float?
    private var hoppedAt: Float = -.infinity
    /// Until when he leans out of a snowball's way.
    private var leaningUntil: Float = -.infinity

    init(x: Float) {
        self.x = x
    }

    var hatOn: Bool { hat == .onHead }

    /// Anything about him changing that needs drawing; once he stands still, the screen can rest.
    var isMoving: Bool {
        [.rising, .slumping].contains(stage) || (stage == .hiding && form > 0) || abs(wobble) > 0.002 || abs(spin) > 0.02 || wave > 0 || hop > 0
            || throwAt != nil || hatMoving
    }

    private var hatMoving: Bool {
        switch hat {
        case .flying, .returning: true
        case .onHead, .lying: false
        }
    }

    /// Left, bottom, right and top of him on the screen.
    var bounds: SIMD4<Float> {
        SIMD4(x - Self.width / 2, base + hop, x + Self.width / 2, base + hop + Self.height * form)
    }

    /// Where the snowplow must leave the drift alone.
    var footing: ClosedRange<Float> { (x - Self.width / 2)...(x + Self.width / 2) }

    private var head: SIMD2<Float> { SIMD2(x, base + hop + Self.height * form * 0.85) }

    func step(dt: Float, in world: Surroundings, effects: SnowEffects) {
        clock += dt
        let ground = world.ground
        settle(on: ground, dt: dt)
        switch stage {
        case .waiting:
            if !world.focus, !world.covered, clock - brokenAt >= Self.rebuildDelay, meanDrift(ground) > Self.threshold {
                stage = .rising
                riseRate = 1 / Self.riseTime
                hat = .onHead
            }
        case .rising:
            if world.covered {
                stage = .hiding
                break
            }
            let wanted = min(1, form + dt * riseRate)
            if wanted * Self.volume > taken { gather(wanted * Self.volume - taken, from: ground) }
            form = min(wanted, taken / Self.volume + 1e-4)
            if form >= 1 {
                form = 1
                stage = .standing
            }
        case .standing:
            if world.covered {
                stage = .hiding
            } else if !world.snowing, world.thaws, meanDrift(ground) < 2 {
                stage = .slumping
                dropHat()
            } else {
                behave(world, dt: dt, effects: effects)
            }
        case .hiding:
            if world.covered, !world.snowing, world.thaws, meanDrift(ground) < 2 {
                // Melting away out of sight, he gives his snow back at once.
                form = 0
                stage = .slumping
                dropHat()
            } else if world.covered {
                form = max(0, form - dt / Self.hideTime)
            } else {
                stage = .rising
                riseRate = 1 / Self.riseTime
            }
        case .slumping:
            if world.snowing {
                stage = .rising
                riseRate = 1 / Self.riseTime
                break
            }
            form = max(0, form - dt / Self.slumpTime)
            let keep = Self.volume * form
            if taken > keep {
                pour(taken - keep, onto: ground)
                taken = keep
            }
            if form <= 0 {
                taken = 0
                stage = .waiting
                brokenAt = clock
            }
        }
        rock(dt: dt)
        moveHat(dt: dt, ground: ground)
        if let at = throwAt, clock >= at {
            throwAt = nil
            hoppedAt = clock
            let target = SIMD2(Float.random(in: 0.15...0.85) * world.screen.x, Float.random(in: 0.35...0.85) * world.screen.y)
            effects.splat(at: target, big: true)
        }
        let sinceHop = clock - hoppedAt
        hop = sinceHop < 0.4 ? 14 * sin(sinceHop / 0.4 * .pi) : 0
        let sinceWave = clock - wavedAt
        wave = sinceWave < 1.6 ? sin(min(1, sinceWave / 0.3) * .pi / 2) * (sinceWave > 1.3 ? (1.6 - sinceWave) / 0.3 : 1) : 0
        waveSwing = wave > 0 ? sin(sinceWave * 14) : 0
    }

    /// The wind takes him apart and carries his snow off.
    func knockOver(direction: Float, effects: SnowEffects) {
        guard taken > 0 || form > 0 else { return }
        let pieces = 24
        let each = taken / Float(pieces)
        for _ in 0..<pieces {
            let at = SIMD2(x + Float.random(in: -0.4...0.4) * Self.width, base + Float.random(in: 0...1) * Self.height * form)
            effects.fling(each, at: at, velocity: SIMD2(direction * Float.random(in: 300...600), Float.random(in: 50...250)))
        }
        if hat == .onHead, form > 0.8 {
            hat = .flying(position: head + SIMD2(0, 10), angle: 0)
            hatVelocity = SIMD2(direction * 400, 200)
            hatSpin = direction * -6
        }
        taken = 0
        form = 0
        stage = .waiting
        brokenAt = clock
        pokes = []
        throwAt = nil
    }

    /// Made at once for a game of snowballs, out of a heap of fresh snow, rising in `quickRise` seconds.
    func buildNow() {
        guard stage != .standing else { return }
        taken = Self.volume
        stage = .rising
        riseRate = 1 / Self.quickRise
        hat = .onHead
    }

    /// A snowball striking `point`: he rocks away from it, and a hit high up knocks his doppi off.
    func hit(at point: SIMD2<Float>) -> Bool {
        guard stage == .standing, clock >= leaningUntil else { return false }
        let box = bounds
        guard point.x >= box.x - 6, point.x <= box.z + 6, point.y >= box.y - 6, point.y <= box.w + 6 else { return false }
        let away: Float = point.x < x ? 1 : -1
        spin += away * 2.5
        if hat == .onHead, point.y > box.y + (box.w - box.y) * 0.6 { knockHat(away) }
        return true
    }

    /// The tip of his right twig, where his snowballs leave from.
    var hand: SIMD2<Float> {
        let angle = wobble - 0.45 + wave * 1.5
        return SIMD2(x, base + hop) + SIMD2(13, 52) + SIMD2(cos(angle), sin(angle)) * 28
    }

    /// Leans out of the way of a snowball, `direction` the way he goes.
    func lean(_ direction: Float) {
        spin += (direction < 0 ? -1 : 1) * 4
        leaningUntil = clock + 0.6
    }

    /// Swings his arm up, as he throws.
    func windUp() {
        wavedAt = clock - 0.15
    }

    /// He won the round: a jump and a wave.
    func cheer() {
        hoppedAt = clock
        wavedAt = clock
    }

    /// He lost it: he sags to one side.
    func sulk() {
        spin -= 1.5
    }

    /// Where along the screen's bottom he stands: in the corner away from the Dock, clear of any pumpkin.
    static func spot(width: Float, dock: DockSide, pumpkins: [ClosedRange<Float>]) -> Float {
        let fromLeft = dock != .left
        var x = fromLeft ? 140 : width - 140
        for pumpkin in pumpkins.sorted(by: { fromLeft ? $0.lowerBound < $1.lowerBound : $0.lowerBound > $1.lowerBound }) {
            let body = (x - Self.width / 2)...(x + Self.width / 2)
            guard body.overlaps(pumpkin) else { continue }
            // Further in toward the middle, past the pumpkin.
            x = fromLeft ? pumpkin.upperBound + Self.width / 2 + 4 : pumpkin.lowerBound - Self.width / 2 - 4
        }
        return min(max(x, Self.width / 2), width - Self.width / 2)
    }

    // MARK: - Standing

    private func behave(_ world: Surroundings, dt: Float, effects: SnowEffects) {
        guard let cursor = world.cursor else { return }
        let toCursor = cursor - head
        let length = simd_length(toCursor)
        gaze = length > 1 ? toCursor / max(length, 60) : .zero
        let middle = SIMD2(x, base + Self.height / 2)
        if simd_distance(cursor, middle) < Self.height * 1.5, clock - wavedAt >= Self.waveGap { wavedAt = clock }
        // A jump of more than 400 points between frames is the cursor first seen or come from another display, not a swipe.
        guard let last = world.lastCursor, dt > 0, simd_distance(cursor, last) <= 400 else { return }
        let speed = simd_distance(cursor, last) / dt
        guard speed >= Self.pokeSpeed, crosses(from: last, to: cursor), clock - (pokes.last ?? -.infinity) > 0.5 else { return }
        // A quick swipe through him.
        let direction: Float = cursor.x >= last.x ? 1 : -1
        spin += direction * 3
        if hat == .onHead { knockHat(direction) }
        pokes = pokes.filter { clock - $0 < Self.pokeWindow } + [clock]
        if pokes.count >= 3 {
            pokes = []
            throwAt = clock + 1
        }
    }

    /// Whether the cursor's path went through him.
    private func crosses(from a: SIMD2<Float>, to b: SIMD2<Float>) -> Bool {
        let box = bounds
        // Clip the segment against the box.
        var low: Float = 0, high: Float = 1
        let d = b - a
        for (p, q) in [(-d.x, a.x - box.x), (d.x, box.z - a.x), (-d.y, a.y - box.y), (d.y, box.w - a.y)] {
            if p == 0 {
                if q < 0 { return false }
            } else {
                let t = q / p
                if p < 0 { low = max(low, t) } else { high = min(high, t) }
            }
        }
        return low <= high
    }

    private func knockHat(_ direction: Float) {
        hat = .flying(position: head + SIMD2(0, 10), angle: 0)
        hatVelocity = SIMD2(direction * 120, 160)
        hatSpin = direction * -5
        hatChangedAt = clock
    }

    private func dropHat() {
        guard hat == .onHead else { return }
        hat = .flying(position: head + SIMD2(0, 10), angle: 0)
        hatVelocity = SIMD2(30, 0)
        hatSpin = -2
        hatChangedAt = clock
    }

    private func moveHat(dt: Float, ground: SnowLayer) {
        switch hat {
        case .onHead:
            break
        case .flying(var position, var angle):
            hatVelocity.y -= 900 * dt
            position += hatVelocity * dt
            angle += hatSpin * dt
            let floor = ground.surface(ground.clampedIndex(at: position.x))
            if position.y <= floor {
                hat = .lying(position: SIMD2(position.x, floor))
                hatChangedAt = clock
            } else {
                hat = .flying(position: position, angle: angle)
            }
        case .lying(let position):
            // Slumping or blown away, he doesn't pick it up again.
            if stage == .standing, clock - hatChangedAt >= Self.hatRest {
                hat = .returning(from: position, progress: 0)
                hatChangedAt = clock
            }
        case .returning(let from, _):
            let progress = (clock - hatChangedAt) / Self.hatReturn
            hat = progress >= 1 ? .onHead : .returning(from: from, progress: progress)
        }
    }

    private func rock(dt: Float) {
        // A stiff spring: he sways back upright in a second or two.
        let stiffness: Float = 60, damping: Float = 5
        spin += (-stiffness * wobble - damping * spin) * dt
        wobble = max(-0.35, min(0.35, wobble + spin * dt))
    }

    // MARK: - Snow

    /// The drift's mean depth around him.
    private func meanDrift(_ ground: SnowLayer) -> Float {
        let range = columns(within: Self.reach, of: ground)
        return range.reduce(0) { $0 + ground.heights[$1] } / Float(range.count)
    }

    private func columns(within reach: Float, of ground: SnowLayer) -> ClosedRange<Int> {
        ground.clampedIndex(at: x - reach)...ground.clampedIndex(at: x + reach)
    }

    /// Takes `amount` from the drift either side of him, most from the middle of each side and none at its ends, so the
    /// drift dips without steps; never more than half of a column at a time.
    private func gather(_ amount: Float, from ground: SnowLayer) {
        let inner = Self.width / 2
        let ring = columns(within: Self.reach, of: ground).filter { abs(ground.centerX($0) - x) > inner }
        let weights = ring.map { sin((abs(ground.centerX($0) - x) - inner) / (Self.reach - inner) * .pi) }
        let total = weights.reduce(0, +) * ground.columnWidth
        guard total > 0 else { return }
        var moved: Float = 0
        for (i, weight) in zip(ring, weights) {
            let height = ground.heights[i]
            let change = min(amount * weight / total, height * 0.5)
            ground.set(i, height - change)
            moved += change * ground.columnWidth
        }
        taken += moved
    }

    /// Gives snow back to the drift around his feet.
    private func pour(_ amount: Float, onto ground: SnowLayer) {
        let under = columns(within: Self.width, of: ground)
        let each = amount / (Float(under.count) * ground.columnWidth)
        for i in under { ground.set(i, ground.heights[i] + each) }
    }

    /// His feet rest on the drift's surface, sunk a little into it, easing up and down as it changes.
    private func settle(on ground: SnowLayer, dt: Float) {
        let under = columns(within: Self.width / 2, of: ground)
        let surface = under.reduce(0) { $0 + ground.surface($1) } / Float(under.count)
        let target = max(ground.base.y, surface - Self.sink)
        base = form == 0 ? target : base + (target - base) * min(1, dt * 3)
    }
}
