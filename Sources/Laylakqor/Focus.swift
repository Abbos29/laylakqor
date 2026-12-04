import Foundation

/// 25 minutes of work, over which a drift grows to its full height. Kept by the clock, so a sleeping Mac doesn't stop it.
struct Focus {
    static let length: TimeInterval = 25 * 60
    let start: Date

    private func elapsed(at date: Date) -> TimeInterval {
        min(max(date.timeIntervalSince(start), 0), Self.length)
    }

    /// From 0 at the start to 1 at the end.
    func progress(at date: Date) -> Float {
        Float(elapsed(at: date) / Self.length)
    }

    func minutesLeft(at date: Date) -> Int {
        Int(((Self.length - elapsed(at: date)) / 60).rounded(.up))
    }

    func isOver(at date: Date) -> Bool {
        elapsed(at: date) >= Self.length
    }
}
