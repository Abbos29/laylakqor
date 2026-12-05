import AppKit

enum Snowfall: Int, CaseIterable {
    case off, light, steady, heavy, variable

    var title: String {
        switch self {
        case .off: tr("snowfall.off")
        case .light: tr("snowfall.light")
        case .steady: tr("snowfall.steady")
        case .heavy: tr("snowfall.heavy")
        case .variable: tr("snowfall.variable")
        }
    }

    var flakesPerMegapoint: Float {
        switch self {
        case .off: 0
        case .light: 150
        case .steady: 380
        case .heavy: 800
        case .variable: 380
        }
    }
}

enum Preferences {
    private static let defaults = UserDefaults.standard
    private static let snowfallKey = "snowfall"
    private static let behindWindowsKey = "behindWindows"
    private static let meltSnowKey = "meltSnow"
    private static let accumulateKey = "accumulate"
    private static let snowOnWindowsKey = "snowOnWindows"
    private static let welcomedKey = "welcomed"
    private static let showInScreenshotsKey = "showInScreenshots"
    private static let halloweenKey = "halloween"
    private static let garlandChoiceKey = "garlandChoice"
    private static let modeKey = "mode"
    private static let skippedNavruzKey = "skippedNavruz"
    private static let placeKey = "place"
    private static let languageKey = "language"
    private static let soundsKey = "sounds"
    private static let snowmanKey = "snowman"
    private static let plowKey = "plow"

    static func registerDefaults() {
        let calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        defaults.register(defaults: [
            snowfallKey: (calm ? Snowfall.light : .steady).rawValue,
            behindWindowsKey: false,
            meltSnowKey: true,
            accumulateKey: true,
            snowOnWindowsKey: true,
            showInScreenshotsKey: false,
            halloweenKey: true,
            soundsKey: true,
            snowmanKey: true,
            plowKey: true,
        ])
    }

    static var snowfall: Snowfall {
        get { Snowfall(rawValue: defaults.integer(forKey: snowfallKey)) ?? .steady }
        set { defaults.set(newValue.rawValue, forKey: snowfallKey) }
    }

    static var snowOnWindows: Bool {
        get { defaults.bool(forKey: snowOnWindowsKey) }
        set { defaults.set(newValue, forKey: snowOnWindowsKey) }
    }

    static var accumulate: Bool {
        get { defaults.bool(forKey: accumulateKey) }
        set { defaults.set(newValue, forKey: accumulateKey) }
    }

    static var meltSnow: Bool {
        get { defaults.bool(forKey: meltSnowKey) }
        set { defaults.set(newValue, forKey: meltSnowKey) }
    }

    static var welcomed: Bool {
        get { defaults.bool(forKey: welcomedKey) }
        set { defaults.set(newValue, forKey: welcomedKey) }
    }

    static var behindWindows: Bool {
        get { defaults.bool(forKey: behindWindowsKey) }
        set { defaults.set(newValue, forKey: behindWindowsKey) }
    }

    static var showInScreenshots: Bool {
        get { defaults.bool(forKey: showInScreenshotsKey) }
        set { defaults.set(newValue, forKey: showInScreenshotsKey) }
    }

    /// The language chosen in the menu; nil follows the system.
    static var language: String? {
        get { defaults.string(forKey: languageKey) }
        set { defaults.set(newValue, forKey: languageKey) }
    }

    /// Whether the garland and the snowballs are heard, and the end of a focus session.
    static var sounds: Bool {
        get { defaults.bool(forKey: soundsKey) }
        set { defaults.set(newValue, forKey: soundsKey) }
    }

    /// Whether a snowman is built in the corner while it snows.
    static var snowman: Bool {
        get { defaults.bool(forKey: snowmanKey) }
        set { defaults.set(newValue, forKey: snowmanKey) }
    }

    /// Whether the snowplow comes now and then, and at the end of a focus session.
    static var plow: Bool {
        get { defaults.bool(forKey: plowKey) }
        set { defaults.set(newValue, forKey: plowKey) }
    }

    static var halloween: Bool {
        get { defaults.bool(forKey: halloweenKey) }
        set { defaults.set(newValue, forKey: halloweenKey) }
    }

    /// The garland turned on or off in the menu this season; nil leaves it to the dates.
    static var garlandChoice: GarlandChoice? {
        get { defaults.data(forKey: garlandChoiceKey).flatMap { try? JSONDecoder().decode(GarlandChoice.self, from: $0) } }
        set { defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: garlandChoiceKey) }
    }

    static var mode: ModeChoice {
        get {
            ModeChoice(
                chosen: defaults.string(forKey: modeKey).flatMap(Mode.init) ?? .snow,
                skippedNavruz: defaults.object(forKey: skippedNavruzKey) as? Int
            )
        }
        set {
            defaults.set(newValue.chosen.rawValue, forKey: modeKey)
            defaults.set(newValue.skippedNavruz, forKey: skippedNavruzKey)
        }
    }

    /// The city whose weather the snowfall follows; nil when it follows none.
    static var place: Place? {
        get { defaults.data(forKey: placeKey).flatMap { try? JSONDecoder().decode(Place.self, from: $0) } }
        set { defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: placeKey) }
    }
}
