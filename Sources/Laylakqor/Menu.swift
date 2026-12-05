import AppKit
import ServiceManagement

/// A menu item that runs a closure.
private final class ActionItem: NSMenuItem {
    private let run: () -> Void

    init(_ title: String, on: Bool = false, enabled: Bool = true, run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(act), keyEquivalent: "")
        target = self
        state = on ? .on : .off
        isEnabled = enabled
    }

    required init(coder: NSCoder) { fatalError() }

    @objc private func act() { run() }
}

/// The menu is put together anew each time it opens, so it always speaks the current language.
extension AppDelegate: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.autoenablesItems = false
        let mode = mode.rawValue

        menu.addItem(.sectionHeader(title: tr("intensity")))
        snowfallSlider.snowfall = shownSnowfall
        snowfallSlider.changed = { [unowned self] in choose($0) }
        let slider = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        slider.view = snowfallSlider
        menu.addItem(slider)
        menu.addItem(.separator())

        addSubmenu(tr("mode"), to: menu, Mode.allCases.map { mode in
            ActionItem(mode.title, on: mode == self.mode) { [unowned self] in choose(mode) }
        })
        let now = Date()
        if let focus {
            menu.addItem(ActionItem(tr("focus.stop", focus.minutesLeft(at: now)), on: true) { [unowned self] in stopFocus(completed: false) })
        } else {
            menu.addItem(ActionItem(tr("focus.start")) { [unowned self] in startFocus() })
        }
        if game != nil {
            menu.addItem(ActionItem(tr("snowballs.stop"), on: true) { [unowned self] in endGame() })
        } else if Self.offersSnowballs(mode: self.mode, focusing: focus != nil) {
            menu.addItem(ActionItem(tr("snowballs")) { [unowned self] in startGame() })
        }
        addSubmenu(tr("weather"), to: menu, weatherItems(now: now))
        if let line = weatherLine(now: now) { menu.addItem(ActionItem(line, enabled: false) {}) }
        if NewYear.isListed(at: now) {
            let hangs = NewYear.garlandHangs(at: now, choice: Preferences.garlandChoice)
            menu.addItem(ActionItem(tr("garland"), on: hangs) { [unowned self] in
                Preferences.garlandChoice = GarlandChoice(on: !hangs, season: NewYear.season(of: now) ?? 0)
                refreshSeasons()
            })
        }
        if Halloween.isSeason() {
            menu.addItem(ActionItem(tr("halloween"), on: Preferences.halloween) { [unowned self] in
                Preferences.halloween.toggle()
                refreshSeasons()
            })
        }
        menu.addItem(.separator())

        menu.addItem(ActionItem(tr("piles.\(mode)"), on: Preferences.accumulate) { [unowned self] in toggleAccumulate() })
        menu.addItem(ActionItem(tr("melts.\(mode)"), on: Preferences.meltSnow, enabled: Preferences.accumulate) { [unowned self] in toggleMelt() })
        menu.addItem(ActionItem(tr("windows.\(mode)"), on: Preferences.snowOnWindows) { [unowned self] in toggleSnowOnWindows() })
        let lies = screens.contains { $0.simulation.hasSnow || $0.simulation.spriteCount > 0 }
        menu.addItem(ActionItem(tr("clear.\(mode)"), enabled: lies) { [unowned self] in blowAway() })
        if self.mode == .snow {
            menu.addItem(ActionItem(tr("snowman"), on: Preferences.snowman) { [unowned self] in toggleSnowman() })
            menu.addItem(ActionItem(tr("plow"), on: Preferences.plow) { Preferences.plow.toggle() })
        }
        menu.addItem(.separator())

        menu.addItem(ActionItem(tr("behind"), on: Preferences.behindWindows) { [unowned self] in toggleBehindWindows() })
        menu.addItem(ActionItem(tr("screenshots"), on: Preferences.showInScreenshots) { [unowned self] in toggleScreenshots() })
        menu.addItem(ActionItem(tr("sounds"), on: Preferences.sounds) { Preferences.sounds.toggle() })
        menu.addItem(.separator())

        // In every language at once, to be found by whoever can't read the current one.
        addSubmenu("Til / Язык / Language", to: menu, [
            ActionItem(tr("language.system"), on: Preferences.language == nil) { Preferences.language = nil },
        ] + Language.allCases.map { language in
            ActionItem(language.name, on: Preferences.language == language.rawValue) { Preferences.language = language.rawValue }
        })
        let opensAtLogin = SMAppService.mainApp.status == .enabled
        menu.addItem(ActionItem(tr("login"), on: opensAtLogin) { Self.openAtLogin(!opensAtLogin) })
        menu.addItem(ActionItem(tr("updates")) { NSWorkspace.shared.open(Self.page.appendingPathComponent("releases")) })
        menu.addItem(ActionItem(tr("about")) { Self.showAbout() })
        let quit = ActionItem(tr("quit")) { NSApp.terminate(nil) }
        quit.keyEquivalent = "q"
        menu.addItem(quit)
    }

    private func addSubmenu(_ title: String, to menu: NSMenu, _ items: [NSMenuItem]) {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        items.forEach(submenu.addItem)
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu
    }

    private func weatherItems(now: Date) -> [NSMenuItem] {
        let place = weather.place
        var items: [NSMenuItem] = [ActionItem(tr("weather.off"), on: place == nil) { [unowned self] in follow(nil) }, .separator()]
        for city in Place.uzbekistan {
            items.append(ActionItem(city.title, on: city == place) { [unowned self] in follow(city) })
        }
        items.append(.separator())
        if let place, place.key == nil { items.append(ActionItem(place.title, on: true) {}) }
        items.append(ActionItem(tr("weather.other")) { [unowned self] in
            // Once the menu is gone, and not from the main queue: a dialog opened there would stop the snow.
            RunLoop.main.perform { CitySearch.run { self.follow($0) } }
        })
        return items
    }

    /// The weather the snowfall follows, so it's clear why no snow falls.
    private func weatherLine(now: Date) -> String? {
        guard let place = weather.place else { return nil }
        guard let report = weather.report, report.isFresh(at: now) else {
            return tr(weather.failures == 0 ? "weather.loading" : "weather.nodata", place.title)
        }
        let snow = switch report.snowfall {
        case .off: tr("weather.snow.off")
        case .light: tr("weather.snow.light")
        case .steady, .variable: tr("weather.snow.steady")
        case .heavy: tr("weather.snow.heavy")
        }
        return tr("weather.now", place.title, Self.degrees(report.temperature), snow)
    }

    static func degrees(_ temperature: Double) -> String {
        let whole = Int(temperature.rounded())
        return (whole > 0 ? "+\(whole)" : whole < 0 ? "−\(-whole)" : "0") + "°"
    }

    private static let page = URL(string: "https://github.com/Abbos29/laylakqor")!

    private static func openAtLogin(_ opens: Bool) {
        do {
            if opens { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Laylakqor: login item change failed: \(error)")
        }
    }

    private static func showAbout() {
        let lines = [
            (tr("about.source"), page.absoluteString),
            (tr("about.origin"), "https://github.com/mbezruchko/Snowhush"),
            (tr("about.weather"), "https://open-meteo.com/"),
        ]
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.paragraphSpacing = 4
        let credits = NSMutableAttributedString()
        for (text, link) in lines {
            credits.append(NSAttributedString(string: text + "\n", attributes: [
                .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize), .link: URL(string: link)!, .paragraphStyle: style,
            ]))
        }
        let license = (credits.string as NSString).range(of: "CC BY 4.0")
        if license.location != NSNotFound { credits.addAttribute(.link, value: URL(string: "https://creativecommons.org/licenses/by/4.0/")!, range: license) }
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
}
