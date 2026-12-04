import Foundation

/// The New Year: a garland from December 25 to January 2 and a countdown to midnight.
enum NewYear {
    enum Moment: Equatable {
        case count(Int)
        case greeting
    }

    /// Lets the garland be previewed on any day: defaults write io.github.abbos29.Laylakqor previewNewYear -bool true
    static var isPreviewed: Bool { UserDefaults.standard.bool(forKey: "previewNewYear") }

    static func isSeason(at date: Date) -> Bool {
        let parts = Calendar.seasons.dateComponents([.month, .day], from: date)
        return parts.month == 12 && (parts.day ?? 0) >= 25 || parts.month == 1 && (parts.day ?? 0) <= 2
    }

    /// Whether midnight comes within a minute or so, or has just passed.
    static func isNear(at date: Date) -> Bool {
        (0...15).contains { moment(at: date + Double($0) * 5) != nil }
    }

    private static let launch = Date()

    /// The time the countdown goes by.
    /// Lets it be previewed: with defaults write io.github.abbos29.Laylakqor previewMidnight -bool true
    /// midnight comes 20 seconds after the app starts.
    static func now() -> Date {
        guard UserDefaults.standard.bool(forKey: "previewMidnight"),
              let midnight = Calendar.seasons.date(from: DateComponents(year: 2027, month: 1, day: 1)) else { return Date() }
        return midnight - 20 + Date().timeIntervalSince(launch)
    }

    /// What the screen shows around midnight: the last ten seconds of the year one by one, then the greeting for ten more.
    static func moment(at date: Date) -> Moment? {
        let parts = Calendar.seasons.dateComponents([.month, .day, .hour, .minute, .second], from: date)
        guard let hour = parts.hour, let minute = parts.minute, let second = parts.second else { return nil }
        if parts.month == 12, parts.day == 31, hour == 23, minute == 59, second >= 50 { return .count(60 - second) }
        if parts.month == 1, parts.day == 1, hour == 0, minute == 0, second < 10 { return .greeting }
        return nil
    }
}
