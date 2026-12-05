import Foundation

/// 25 minutes of work, over which a drift grows to its full height. Kept by the clock, so a sleeping Mac doesn't stop it.
struct Focus {
    /// 25 minutes; to see one end sooner: defaults write io.github.abbos29.Laylakqor focusLength -float 30
    static var length: TimeInterval { UserDefaults.standard.object(forKey: "focusLength") as? Double ?? 25 * 60 }
    private(set) var start: Date
    private var seen: Date

    init(start: Date) {
        self.start = start
        seen = start
    }

    /// Told the time now and then, the session goes on from where it was when the clock is set back.
    mutating func follow(_ date: Date) {
        if date < seen { start -= seen.timeIntervalSince(date) }
        seen = date
    }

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
