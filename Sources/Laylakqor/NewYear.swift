import Foundation

/// The New Year: a garland, by itself from December 25 to January 2 and when wanted from December 1 to January 14, and a
/// countdown to midnight.
enum NewYear {
    enum Moment: Equatable {
        case count(Int)
        case greeting
    }

    /// Lets the garland be previewed on any day: defaults write io.github.abbos29.Laylakqor previewNewYear -bool true
    static var isPreviewed: Bool { UserDefaults.standard.bool(forKey: "previewNewYear") }

    /// The garland's season, named by the year of its December: from December 1 to January 14 it can be hung.
    static func season(of date: Date) -> Int? {
        let parts = Calendar.seasons.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        if month == 12 { return year }
        if month == 1, day <= 14 { return year - 1 }
        return nil
    }

    /// Whether the menu offers the garland.
    static func isListed(at date: Date) -> Bool { isPreviewed || season(of: date) != nil }

    /// It hangs by itself from December 25 to January 2; at other times of its season only when turned on, and a choice
    /// made in the menu holds until the season ends.
    static func garlandHangs(at date: Date, choice: GarlandChoice?) -> Bool {
        if isPreviewed { return choice?.on ?? true }
        guard let season = season(of: date) else { return false }
        if let choice, choice.season == season { return choice.on }
        return isSeason(at: date)
    }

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

/// The garland turned on or off in the menu, for the season it was done in.
struct GarlandChoice: Codable, Equatable {
    var on: Bool
    var season: Int
}
