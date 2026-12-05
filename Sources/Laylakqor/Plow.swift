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
/// it takes ahead of it as a ridge, which spills over its top in lumps and goes off the far edge of the screen.
final class Plow {
    static let speed: Float = 150
    static let length: Float = 90
    static let height: Float = 45
    /// How tall the ridge in front of the blade grows before it spills.
    static let blade: Float = 24
    /// The share of the drift the blade leaves.
    static let leftBehind: Float = 0.1
    /// How far ahead of the blade the ridge reaches.
    private static let ridge: Float = 20

    /// +1 from left to right.
    let direction: Float
    /// Where the blade's edge is.
    private(set) var front: Float
    /// The snow in the ridge; it lies on the drift ahead of the blade.
    private(set) var carried: Float = 0
    /// The snow pushed off the screen.
    private(set) var removed: Float = 0
    /// How far it has gone, for its wheels.
    private(set) var travelled: Float = 0

    private let screenWidth: Float
    /// The ridge as laid on the drift: how much each column got, to be lifted again before the next scrape.
    private var ridgeLaid: [(column: Int, height: Float)] = []
    private var puffs: Float = 0

    init(direction: Float, screenWidth: Float) {
        self.direction = direction < 0 ? -1 : 1
        self.screenWidth = screenWidth
        front = direction < 0 ? screenWidth : 0
    }

    /// Moves on, scraping `ground` except over `spare`; false once it has left the screen.
    func step(dt: Float, ground: SnowLayer, spare: ClosedRange<Float>?, effects: SnowEffects) -> Bool {
        // A long pause, as after sleep, is taken as a short step.
        let dt = min(dt, 0.1)
        liftRidge(from: ground)
        let from = front
        front += direction * Self.speed * dt
        travelled += Self.speed * dt
        let low = min(from, front), high = max(from, front)
        for i in 0..<ground.count {
            let x = ground.centerX(i)
            guard x >= low, x < high, !(spare?.contains(x) ?? false) else { continue }
            let height = ground.heights[i]
            carried += height * (1 - Self.leftBehind) * ground.columnWidth
            ground.set(i, height * Self.leftBehind)
        }
        let past = direction > 0 ? front >= screenWidth : front <= 0
        if past {
            removed += carried
            carried = 0
        } else {
            layRidge(on: ground, effects: effects)
        }
        puffs += dt * 14
        if puffs >= 1, carried > 0 {
            puffs -= 1
            effects.powder(at: SIMD2(front + direction * 4, Self.blade * 0.6), velocity: SIMD2(direction * Float.random(in: 40...120), Float.random(in: 30...90)))
        }
        let tail = front - direction * Self.length
        return direction > 0 ? tail < screenWidth : tail > 0
    }

    /// The ridge lies on the columns just ahead of the blade, highest at it; what would rise over the blade spills ahead
    /// in lumps.
    private func layRidge(on ground: SnowLayer, effects: SnowEffects) {
        let columns = (0..<ground.count).compactMap { i -> (Int, Float)? in
            let ahead = (ground.centerX(i) - front) * direction
            guard ahead >= 0, ahead < Self.ridge else { return nil }
            return (i, 1 - ahead / Self.ridge)
        }
        let room = columns.reduce(Float(0)) { $0 + $1.1 } * Self.blade * ground.columnWidth
        guard room > 0 else { return }
        while carried > room {
            let lump = min(carried - room, Float.random(in: 4...10))
            carried -= lump
            effects.fling(lump, at: SIMD2(front + direction * 6, Self.blade + 2),
                          velocity: SIMD2(direction * Float.random(in: 160...320), Float.random(in: 120...260)))
        }
        let share = carried / room
        ridgeLaid = columns.map { ($0.0, $0.1 * Self.blade * share) }
        for (i, height) in ridgeLaid { ground.set(i, ground.heights[i] + height) }
    }

    private func liftRidge(from ground: SnowLayer) {
        for (i, height) in ridgeLaid { ground.set(i, ground.heights[i] - height) }
        ridgeLaid = []
    }
}
