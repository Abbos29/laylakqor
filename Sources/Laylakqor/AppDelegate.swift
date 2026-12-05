import AppKit
import MetalKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var device: MTLDevice!
    private(set) var screens: [ScreenSnow] = []
    private var snowfallHeld = false
    private var halloween = false
    private(set) var mode = Mode.snow
    private(set) var focus: Focus?
    let weather = WeatherStation()
    let snowfallSlider = SnowfallSlider()
    private(set) var statusItem: NSStatusItem!
    private var observers: [NSObjectProtocol] = []
    private var screensAsleep = false
    private var screenLocked = false
    private var sessionInactive = false
    private var welcome: WelcomeController?
    private let power = PowerMonitor()
    private var seasonTimer: Timer?
    private var focusTimer: Timer?
    private var midnightTimer: Timer?
    private var plowTimer: Timer?
    private(set) var game: SnowballGame?
    private var garlands: [CGDirectDisplayID: Garland] = [:]
    private let countdown = Countdown()

    func applicationDidFinishLaunching(_ notification: Notification) {
        Preferences.registerDefaults()
        guard let device = MTLCreateSystemDefaultDevice() else {
            NSApp.terminate(nil)
            return
        }
        self.device = device
        mode = Preferences.mode.mode(at: Date())
        snowfallHeld = !Preferences.welcomed
        syncScreens()
        guard !screens.isEmpty else {
            NSApp.terminate(nil)
            return
        }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        weather.changed = { [unowned self] in refreshSnowfall() }
        weather.place = Preferences.place
        refreshSeasons()
        refreshSnowfall()
        // Lets the snowman be seen at once: defaults write io.github.abbos29.Laylakqor previewSnowman -bool true
        if UserDefaults.standard.bool(forKey: "previewSnowman") { screens.forEach { $0.simulation.buildSnowman() } }
        seasonTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.refreshSeasons() }
        let plows = Timer(timeInterval: PlowSchedule.recheck, repeats: true) { [weak self] _ in self?.considerPlows() }
        RunLoop.main.add(plows, forMode: .common)
        plowTimer = plows
        observeSystem()
        if snowfallHeld {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.showWelcome() }
        }
    }

    // MARK: - Displays

    /// One overlay per display: new displays get snow, removed ones lose theirs, the rest follow resolution changes.
    private func syncScreens() {
        let current = NSScreen.screens
        let ids = Set(current.compactMap(\.displayID))
        // Displays added, removed or rearranged: the game's click catcher may no longer cover its display.
        game?.abandon()
        for gone in screens where !ids.contains(gone.displayID) { gone.close() }
        screens.removeAll { !ids.contains($0.displayID) }

        for screen in current {
            if let existing = screens.first(where: { $0.displayID == screen.displayID }) {
                existing.fit(to: screen)
            } else if let snow = ScreenSnow(screen: screen, device: device, snowOnWindows: { Preferences.snowOnWindows }) {
                snow.simulation.snowfallHeld = snowfallHeld
                snow.simulation.snowfallReleased = { [weak self] in self?.releaseSnowfall() }
                snow.halloween = halloween
                snow.simulation.mode = mode
                snow.simulation.focus = focus?.progress(at: Date())
                snow.simulation.snowfall = shownSnowfall
                snow.apply(power.budget)
                screens.append(snow)
            }
        }
        hangGarlands()
        updateActivity()
    }

    private func releaseSnowfall() {
        snowfallHeld = false
        for snow in screens { snow.simulation.snowfallHeld = false }
    }

    private func showWelcome() {
        let welcome = WelcomeController()
        welcome.scatter = { [weak self] pieces in
            guard let self, let first = pieces.first else { return }
            let point = CGPoint(x: CGFloat(first.position.x), y: CGFloat(first.position.y))
            guard let snow = screens.first(where: { $0.window.frame.contains(point) }) ?? screens.first else { return }
            let origin = SIMD2(Float(snow.window.frame.minX), Float(snow.window.frame.minY))
            snow.simulation.scatter(pieces.map { piece in
                var local = piece
                local.position -= origin
                return local
            })
        }
        welcome.skipped = { [weak self] in self?.releaseSnowfall() }
        welcome.finished = { [weak self] in
            Preferences.welcomed = true
            self?.welcome = nil
        }
        self.welcome = welcome
        welcome.show()
    }

    // MARK: - Snow

    /// As outside while the weather in the chosen city is followed, else as chosen.
    var shownSnowfall: Snowfall {
        mode == .snow ? weather.snowfall(chosen: Preferences.snowfall, now: Date()) : Preferences.snowfall
    }

    private func refreshSnowfall() {
        let snowfall = shownSnowfall
        for snow in screens where snow.simulation.snowfall != snowfall { snow.simulation.snowfall = snowfall }
        refreshStatus()
    }

    func choose(_ snowfall: Snowfall) {
        Preferences.snowfall = snowfall
        if mode == .snow { follow(nil) }
        refreshSnowfall()
    }

    func follow(_ place: Place?) {
        Preferences.place = place
        weather.place = place
        refreshSnowfall()
    }

    func choose(_ mode: Mode) {
        Preferences.mode.pick(mode, at: Date())
        refreshMode()
    }

    private func refreshMode() {
        let next = Preferences.mode.mode(at: Date())
        guard next != mode else { return }
        mode = next
        let (direction, calm) = wind
        for snow in screens { snow.simulation.switchMode(to: mode, direction: direction, calm: calm) }
        refreshSnowfall()
    }

    private var wind: (direction: Float, calm: Bool) {
        (screens.first?.simulation.breezeDirection ?? -1, NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }

    func blowAway() {
        let (direction, calm) = wind
        for snow in screens { snow.simulation.blowAway(direction: direction, calm: calm) }
    }

    func toggleAccumulate() {
        Preferences.accumulate.toggle()
        for snow in screens { snow.simulation.accumulates = Preferences.accumulate }
    }

    func toggleMelt() {
        Preferences.meltSnow.toggle()
        for snow in screens { snow.simulation.thaws = Preferences.meltSnow }
    }

    func toggleSnowman() {
        Preferences.snowman.toggle()
        for snow in screens { snow.simulation.snowmanWanted = Preferences.snowman }
    }

    func toggleSnowOnWindows() {
        Preferences.snowOnWindows.toggle()
        if !Preferences.snowOnWindows { screens.forEach { $0.dropWindowSnow() } }
    }

    func toggleBehindWindows() {
        Preferences.behindWindows.toggle()
        for window in screens.map(\.window) + garlands.values.map(\.window) { window.behindWindows = Preferences.behindWindows }
    }

    func toggleScreenshots() {
        Preferences.showInScreenshots.toggle()
        for window in screens.flatMap({ [$0.window, $0.dock.window] }) + garlands.values.map(\.window) {
            window.showsInScreenshots = Preferences.showInScreenshots
        }
        game?.showsInScreenshots = Preferences.showInScreenshots
    }

    private func refreshStatus() {
        guard let button = statusItem?.button else { return }
        let symbol = switch mode {
        case .snow: "snowflake"
        case .autumn: "leaf"
        case .navruz: "camera.macro"
        }
        button.image = halloween ? Halloween.icon : NSImage(systemSymbolName: symbol, accessibilityDescription: "Laylakqor")
        button.appearsDisabled = shownSnowfall == .off && focus == nil
        button.imagePosition = focus == nil ? .imageOnly : .imageLeading
        button.title = focus.map { "\($0.minutesLeft(at: Date()))" } ?? ""
    }

    // MARK: - Focus

    func startFocus(at start: Date = Date()) {
        blowAway()
        focus = Focus(start: start)
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.advanceFocus() }
        RunLoop.main.add(timer, forMode: .common)
        focusTimer = timer
        advanceFocus()
    }

    /// The drift goes with the session: the snowplow clears it when the session ran its course in the snow, the wind
    /// otherwise.
    func stopFocus(completed: Bool) {
        focusTimer?.invalidate()
        focusTimer = nil
        focus = nil
        for snow in screens { snow.simulation.focus = nil }
        switch FocusEnd.sweep(completed: completed, plowOn: Preferences.plow, mode: mode) {
        case .plow: screens.forEach { $0.sendPlow() }
        case .wind: blowAway()
        }
        refreshStatus()
    }

    private func advanceFocus() {
        let now = Date()
        focus?.follow(now)
        guard let focus else { return }
        guard !focus.isOver(at: now) else {
            stopFocus(completed: true)
            if Preferences.sounds {
                let sound = NSSound(named: "Glass")
                sound?.volume = 0.4
                sound?.play()
            }
            return
        }
        for snow in screens { snow.simulation.focus = focus.progress(at: now) }
        let minutes = "\(focus.minutesLeft(at: now))"
        if statusItem.button?.title != minutes { refreshStatus() }
    }

    /// The snowplow comes to each display when its time has come, unless a session or the leaves keep it away.
    private func considerPlows() {
        let allowed = Preferences.plow && mode == .snow && focus == nil && game == nil
        let now = Date()
        for snow in screens { snow.considerPlow(now: now, allowed: allowed) }
    }

    // MARK: - Snowballs

    /// Snowballs need snow, and a focus session is no time for them.
    static func offersSnowballs(mode: Mode, focusing: Bool) -> Bool {
        mode == .snow && !focusing
    }

    /// A round against the snowman on the display the pointer is on.
    func startGame() {
        guard game == nil, Self.offersSnowballs(mode: mode, focusing: focus != nil) else { return }
        let mouse = NSEvent.mouseLocation
        guard let snow = screens.first(where: { $0.screen.frame.contains(mouse) }) ?? screens.first else { return }
        let game = SnowballGame(simulation: snow.simulation, screen: snow.screen, overlay: snow.window, displayID: snow.displayID,
                                garland: garland(on: snow.displayID)) { [weak self] in self?.game = nil }
        self.game = game
        game.start()
    }

    func endGame() {
        game?.end()
    }

    // MARK: - Seasons

    func refreshSeasons() {
        if Halloween.isOn != halloween {
            halloween.toggle()
            for snow in screens { snow.halloween = halloween }
        }
        refreshMode()
        hangGarlands()
        if NewYear.garlandHangs(at: NewYear.now(), choice: Preferences.garlandChoice), midnightTimer == nil, NewYear.isNear(at: NewYear.now()) { watchMidnight() }
        // Weather from over an hour ago no longer counts.
        refreshSnowfall()
    }

    /// The garland hanging on a display, if one does.
    func garland(on displayID: CGDirectDisplayID) -> Garland? { garlands[displayID] }

    private func hangGarlands() {
        let hangs = NewYear.garlandHangs(at: Date(), choice: Preferences.garlandChoice)
        let shown = hangs ? NSScreen.screens : []
        for (id, garland) in garlands where !shown.contains(where: { $0.displayID == id }) {
            garland.close()
            garlands[id] = nil
        }
        for screen in shown {
            guard let id = screen.displayID else { continue }
            if let garland = garlands[id] { garland.fit(to: screen) } else { garlands[id] = Garland(screen: screen) }
        }
    }

    private func watchMidnight() {
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            let now = NewYear.now()
            let hangs = NewYear.garlandHangs(at: now, choice: Preferences.garlandChoice)
            countdown.show(hangs ? NewYear.moment(at: now) : nil)
            guard !hangs || !NewYear.isNear(at: now) else { return }
            timer.invalidate()
            midnightTimer = nil
        }
        RunLoop.main.add(timer, forMode: .common)
        midnightTimer = timer
    }

    // MARK: - System

    private func observeSystem() {
        power.changed = { [unowned self] in screens.forEach { $0.apply(power.budget) } }
        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()

        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.screensAsleep = true }
        observe(workspace, NSWorkspace.screensDidWakeNotification) {
            $0.screensAsleep = false
            $0.weather.refresh()
            $0.refreshSeasons()
        }
        observe(workspace, NSWorkspace.sessionDidResignActiveNotification) { $0.sessionInactive = true }
        observe(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { $0.sessionInactive = false }
        observe(distributed, Notification.Name("com.apple.screenIsLocked")) { $0.screenLocked = true }
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked")) { $0.screenLocked = false }
        observe(.default, NSWindow.didChangeOcclusionStateNotification) { _ in }
        observe(.default, NSApplication.didChangeScreenParametersNotification) { $0.syncScreens() }
        observe(workspace, NSWorkspace.activeSpaceDidChangeNotification) {
            $0.screens.forEach { $0.spaceChanged() }
            $0.garlands.values.forEach { $0.window.holdInPlace() }
        }
        observe(workspace, NSWorkspace.didActivateApplicationNotification) { $0.screens.forEach { $0.watchWindows() } }
    }

    private func observe(
        _ center: NotificationCenter,
        _ name: Notification.Name,
        object: AnyObject? = nil,
        _ change: @escaping (AppDelegate) -> Void
    ) {
        observers.append(center.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
            guard let self else { return }
            change(self)
            self.updateActivity()
        })
    }

    private func updateActivity() {
        let awake = !screensAsleep && !screenLocked && !sessionInactive
        if !awake { game?.setActive(false) }
        for snow in screens {
            snow.setActive(awake && snow.window.occlusionState.contains(.visible), asleep: !awake)
        }
    }
}
