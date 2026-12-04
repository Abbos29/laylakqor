import Foundation

extension Calendar {
    /// The calendar the holidays go by, whichever one the Mac is set to.
    static var seasons: Calendar { Calendar(identifier: .gregorian) }
}

/// What falls on the desktop.
enum Mode: String, CaseIterable {
    case snow, autumn, navruz

    /// Falls in separate leaves or petals rather than as snow.
    var isLeafy: Bool { self != .snow }

    var title: String { tr("mode.\(rawValue)") }
}

/// The mode chosen in the menu. At Navruz petals fall whatever it is, unless another mode is chosen that very year.
struct ModeChoice: Equatable {
    private(set) var chosen: Mode
    /// The last year Navruz was turned down.
    private(set) var skippedNavruz: Int?

    init(chosen: Mode, skippedNavruz: Int? = nil) {
        self.chosen = chosen
        self.skippedNavruz = skippedNavruz
    }

    func mode(at date: Date) -> Mode {
        guard let year = Self.navruz(at: date), year != skippedNavruz else { return chosen }
        return .navruz
    }

    mutating func pick(_ mode: Mode, at date: Date) {
        guard let year = Self.navruz(at: date) else {
            chosen = mode
            return
        }
        if mode == .navruz {
            skippedNavruz = nil
        } else {
            chosen = mode
            skippedNavruz = year
        }
    }

    /// The year of the Navruz being celebrated, from March 20 to 23.
    /// Lets it be previewed on any day: defaults write io.github.abbos29.Laylakqor previewNavruz -bool true
    private static func navruz(at date: Date) -> Int? {
        let parts = Calendar.seasons.dateComponents([.year, .month, .day], from: date)
        let celebrated = parts.month == 3 && (20...23).contains(parts.day ?? 0)
        return celebrated || UserDefaults.standard.bool(forKey: "previewNavruz") ? parts.year : nil
    }
}
