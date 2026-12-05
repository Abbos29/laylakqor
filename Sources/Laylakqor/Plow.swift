import Foundation
import simd

/// When the snowplow comes: every 30 to 40 minutes by the clock, but only to a drift worth clearing.
struct PlowSchedule {
    static let shortest: TimeInterval = 1800
    static let longest: TimeInterval = 2400
    /// The drift's mean depth, in points, above which it is worth clearing.
    static let threshold: Float = 8
    /// How often a drift too shallow, or a plow kept waiting, is looked at again.
    static let recheck: TimeInterval = 30

    private(set) var due: Date
    private let every: TimeInterval?
    private let pick: (ClosedRange<TimeInterval>) -> TimeInterval

    /// `every` fixes the wait, to see the plow without waiting half an hour.
    init(from now: Date, every: TimeInterval? = nil, pick: @escaping (ClosedRange<TimeInterval>) -> TimeInterval = { .random(in: $0) }) {
        self.every = every
        self.pick = pick
        due = now + (every ?? pick(Self.shortest...Self.longest))
    }

    func isDue(at now: Date, drift: Float) -> Bool {
        now >= due && drift > Self.threshold
    }

    mutating func passed(at now: Date) {
        due = now + (every ?? pick(Self.shortest...Self.longest))
    }
}

/// How a focus session's drift is cleared: the plow when the session ran its course in the snow, the wind otherwise.
enum FocusEnd: Equatable {
    case plow, wind

    static func sweep(completed: Bool, plowOn: Bool, mode: Mode) -> FocusEnd {
        completed && plowOn && mode == .snow ? .plow : .wind
    }
}

/// One pass of the snowplow along the bottom of the screen. Its blade scrapes the drift down to a tenth and pushes what
/// it takes ahead of it as a ridge. What the ridge can't hold is thrown aside, off the street, with a little ahead in
/// lumps; the ridge goes off the far edge of the screen. The ridge is held apart from the drift, so the drift's own
/// settling doesn't pull it back under the truck.
final class Plow {
    static let speed: Float = 150
    static let length: Float = 90
    static let height: Float = 45
    /// How tall the ridge in front of the blade grows before it spills.
    static let blade: Float = 24
    /// The share of the drift the blade leaves.
    static let leftBehind: Float = 0.1
    /// The most snow the ridge holds before it spills, in square points.
    static let ridgeRoom: Float = 400

    /// +1 from left to right.
    let direction: Float
    /// Where the blade's edge is.
    private(set) var front: Float
    /// The snow in the ridge ahead of the blade.
    private(set) var carried: Float = 0
    /// The snow pushed off the screen.
    private(set) var removed: Float = 0
    /// How far it has gone, for its wheels.
    private(set) var travelled: Float = 0

    private let screenWidth: Float
    private var puffs: Float = 0
    /// The drift as it was before the pass: the blade leaves a tenth of that, not of what it heaped up itself.
    private var before: [Float]?

    init(direction: Float, screenWidth: Float) {
        self.direction = direction < 0 ? -1 : 1
        self.screenWidth = screenWidth
        front = direction < 0 ? screenWidth : 0
    }

    /// Moves on, scraping `ground` except over `spare`; false once it has left the screen.
    func step(dt: Float, ground: SnowLayer, spare: ClosedRange<Float>?, effects: SnowEffects) -> Bool {
        // A long pause, as after sleep, is taken as a short step.
        let dt = min(dt, 0.1)
        if before == nil { before = ground.heights }
        let from = front
        front += direction * Self.speed * dt
        travelled += Self.speed * dt
        let low = min(from, front), high = max(from, front)
        for i in 0..<ground.count {
            let x = ground.centerX(i)
            guard x >= low, x < high, !(spare?.contains(x) ?? false) else { continue }
            let height = ground.heights[i]
            let was = before.flatMap { $0.indices.contains(i) ? $0[i] : nil } ?? height
            let keep = min(height, was * Self.leftBehind)
            carried += (height - keep) * ground.columnWidth
            ground.set(i, keep)
        }
        let past = direction > 0 ? front >= screenWidth : front <= 0
        if past {
            removed += carried
            carried = 0
        } else {
            spill(effects)
        }
        puffs += dt * 14
        if puffs >= 1, carried > 0 {
            puffs -= 1
            effects.powder(at: SIMD2(front + direction * 4, Self.blade * 0.6), velocity: SIMD2(direction * Float.random(in: 40...120), Float.random(in: 30...90)))
        }
        let tail = front - direction * Self.length
        return direction > 0 ? tail < screenWidth : tail > 0
    }

    /// The column right ahead of the blade, which holds the drift still to be cleared; nil before it reaches the screen.
    func bladeColumn(on ground: SnowLayer) -> Int? {
        ground.index(at: front + direction * ground.columnWidth * 0.5)
    }

    /// What would rise over the blade is thrown off it: most of it aside, off the street and out of the picture, in a
    /// plume of powder, and a fifth ahead in lumps, onto the drift still to be cleared.
    private func spill(_ effects: SnowEffects) {
        guard carried > Self.ridgeRoom else { return }
        let excess = carried - Self.ridgeRoom
        carried = Self.ridgeRoom
        var ahead = excess * 0.2
        removed += excess - ahead
        while ahead > 0 {
            let lump = min(ahead, Float.random(in: 4...10))
            ahead -= lump
            effects.fling(lump, at: SIMD2(front + direction * 6, Self.blade + 2),
                          velocity: SIMD2(direction * Float.random(in: 250...650), Float.random(in: 150...450)))
        }
        for _ in 0..<min(4, Int(excess / 20) + 1) {
            effects.powder(at: SIMD2(front + direction * Float.random(in: 0...10), Self.blade * Float.random(in: 0.6...1.2)),
                           velocity: SIMD2(direction * Float.random(in: -60...220), Float.random(in: 120...320)))
        }
    }
}
