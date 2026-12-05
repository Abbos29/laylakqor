import Foundation
import simd

/// A round of snowballs: a minute long, the score kept, throws limited. It doesn't know who the opponent is, so the
/// snowman can stand in for a player on another Mac.
struct SnowballMatch {
    static let length: TimeInterval = 60
    static let throwsPerSecond = 4
    /// How near the cursor an opponent's snowball must land to count.
    static let hitRadius: Float = 60

    enum Outcome: Equatable {
        case won, lost, draw
    }

    private(set) var player = 0
    private(set) var opponent = 0
    private let start: TimeInterval
    private var endedAt: TimeInterval?
    private var throwTimes: [TimeInterval] = []

    init(start: TimeInterval) {
        self.start = start
    }

    func timeLeft(at time: TimeInterval) -> TimeInterval {
        max(0, min(Self.length, (endedAt ?? start + Self.length) - time))
    }

    func isOver(at time: TimeInterval) -> Bool {
        time >= (endedAt ?? start + Self.length)
    }

    func progress(at time: TimeInterval) -> Double {
        max(0, min(1, (time - start) / Self.length))
    }

    mutating func end(at time: TimeInterval) {
        endedAt = min(endedAt ?? .infinity, time)
    }

    /// Whether a snowball may be thrown now; one that may is counted.
    mutating func mayThrow(at time: TimeInterval) -> Bool {
        throwTimes = throwTimes.filter { time - $0 < 1 }
        guard !isOver(at: time), throwTimes.count < Self.throwsPerSecond else { return false }
        throwTimes.append(time)
        return true
    }

    mutating func scorePlayer(at time: TimeInterval) {
        guard !isOver(at: time) else { return }
        player += 1
    }

    /// The opponent's snowball landed at `point`: it counts if the cursor wasn't moved out of its way.
    mutating func opponentLanded(at point: SIMD2<Float>, cursor: SIMD2<Float>, time: TimeInterval) -> Bool {
        guard !isOver(at: time), simd_distance(point, cursor) < Self.hitRadius else { return false }
        opponent += 1
        return true
    }

    var outcome: Outcome {
        player > opponent ? .won : player < opponent ? .lost : .draw
    }

    /// The wait before the snowman's next throw: shorter as the round goes on.
    static func opponentGap(progress: Double, pick: (ClosedRange<Double>) -> Double = { .random(in: $0) }) -> TimeInterval {
        pick(1.2...(2.8 - 1.0 * min(max(progress, 0), 1)))
    }

    /// How likely the snowman leans out of the way of a snowball: more so as the round goes on.
    static func dodgeChance(progress: Double) -> Double {
        0.2 + 0.2 * min(max(progress, 0), 1)
    }
}
