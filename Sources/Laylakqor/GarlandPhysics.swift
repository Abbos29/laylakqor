import CoreGraphics
import Foundation

/// The garland's bulbs as pendulums on a springy wire: the cursor knocks them the way it goes, they pass a little of it
/// to their neighbours and swing out over a few seconds. Each bulb rings a note of its own, but only to a deliberate
/// sweep along the garland, not to the cursor on its way up to the menu bar.
struct GarlandPhysics {
    /// Swings a second, as of a light glass bauble a few centimetres long.
    static let frequency = 1.5
    static let maxAngle = 35.0 * .pi / 180
    /// How fast the cursor must go, in points a second, for a bulb to ring.
    static let chimeSpeed = 400.0
    /// How close the cursor must pass a bulb's glass to touch it.
    static let reach = 14.0
    /// The least time between two rings of one bulb.
    static let chimeGap = 0.15
    /// A pause longer than this ends a sweep.
    static let sweepGap = 0.3
    /// C6, and the major pentatonic scale over two octaves above it, in semitones.
    static let base = 1046.5
    static let steps: [Double] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]

    struct Touch: Equatable {
        let bulb: Int
        let speed: Double
        let chimes: Bool
    }

    /// Below its cap, where it hangs from the wire.
    private static let glassDrop = 6.0
    /// How much swing a knock gives, in radians a second per point a second.
    private static let kick = 0.0027
    private static let hardest = 2500.0
    private static let damping = 0.1
    private static let shares: [(offset: Int, share: Double)] = [(-2, 0.12), (-1, 0.35), (1, 0.35), (2, 0.12)]

    private let caps: [CGPoint]
    /// Above zero the glass swings toward +x.
    private(set) var angles: [Double]
    private var spins: [Double]
    private var rungAt: [Double]
    private var sweep: (last: Double, bulbs: Set<Int>)?

    init(caps: [CGPoint]) {
        self.caps = caps
        angles = Array(repeating: 0, count: caps.count)
        spins = Array(repeating: 0, count: caps.count)
        rungAt = Array(repeating: -.infinity, count: caps.count)
    }

    var isStill: Bool {
        let omega = 2 * .pi * Self.frequency
        let rest = 0.5 * .pi / 180
        return zip(angles, spins).allSatisfy { abs($0) < rest && abs($1) < omega * rest }
    }

    func glass(_ bulb: Int) -> CGPoint {
        let cap = caps[bulb]
        return CGPoint(x: cap.x + sin(angles[bulb]) * Self.glassDrop, y: cap.y - cos(angles[bulb]) * Self.glassDrop)
    }

    static func note(_ bulb: Int) -> Double {
        base * pow(2, steps[bulb % steps.count] / 12)
    }

    /// The cursor went from `from` to `to` in `dt` seconds, at `time`: the bulbs it passed are knocked, and some ring;
    /// none rings with `rings` false, as for a window dragged along under the garland.
    mutating func move(from: CGPoint, to: CGPoint, dt: Double, at time: Double, rings: Bool = true) -> [Touch] {
        guard dt > 0 else { return [] }
        let dx = Double(to.x - from.x), dy = Double(to.y - from.y)
        let speed = hypot(dx, dy) / dt
        let along = (0..<caps.count).filter { distance(from: glass($0), toSegment: from, to) <= Self.reach }
        guard !along.isEmpty else { return [] }
        // Along the way it went: left to right going right.
        let touched = dx < 0 ? along.reversed() : along
        if let sweep, time - sweep.last > Self.sweepGap { self.sweep = nil }
        var touches: [Touch] = []
        for bulb in touched {
            var bulbs = sweep?.bulbs ?? []
            bulbs.insert(bulb)
            sweep = (time, bulbs)
            let sideways = abs(dx) >= 2 * abs(dy)
            let chimes = rings && speed >= Self.chimeSpeed && (sideways || bulbs.count >= 2) && time - rungAt[bulb] >= Self.chimeGap
            if chimes { rungAt[bulb] = time }
            // Mostly the sideways part pushes; straight up or down it is only nudged, away from where it passed.
            let direction = dx != 0 ? (dx > 0 ? 1.0 : -1.0) : (glass(bulb).x >= to.x ? 1.0 : -1.0)
            knock(bulb, speed: (abs(dx) + 0.3 * abs(dy)) / dt, direction: direction)
            touches.append(Touch(bulb: bulb, speed: speed, chimes: chimes))
        }
        return touches
    }

    /// Sets the bulb swinging toward `direction`, as hard as `speed`, and the wire passes some of it along.
    mutating func knock(_ bulb: Int, speed: Double, direction: Double) {
        let push = min(speed, Self.hardest) * Self.kick * (direction < 0 ? -1 : 1)
        spins[bulb] += push
        for (offset, share) in Self.shares where caps.indices.contains(bulb + offset) {
            spins[bulb + offset] += push * share
        }
    }

    mutating func step(dt: Double) {
        let omega = 2 * .pi * Self.frequency
        // A long pause, as after sleep, is taken as a short step.
        var left = min(dt, 0.1)
        while left > 0 {
            let h = min(left, 1.0 / 120)
            left -= h
            for k in angles.indices {
                spins[k] += (-omega * omega * sin(angles[k]) - 2 * Self.damping * omega * spins[k]) * h
                angles[k] += spins[k] * h
                if abs(angles[k]) > Self.maxAngle {
                    // The wire won't let it swing further: it comes back off the limit.
                    angles[k] = angles[k] < 0 ? -Self.maxAngle : Self.maxAngle
                    spins[k] *= -0.3
                }
            }
        }
    }

    private func distance(from point: CGPoint, toSegment a: CGPoint, _ b: CGPoint) -> Double {
        let abx = Double(b.x - a.x), aby = Double(b.y - a.y)
        let apx = Double(point.x - a.x), apy = Double(point.y - a.y)
        let length = abx * abx + aby * aby
        let t = length > 0 ? max(0, min(1, (apx * abx + apy * aby) / length)) : 0
        return hypot(apx - t * abx, apy - t * aby)
    }
}
