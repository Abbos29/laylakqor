import AppKit

/// A round of snowballs against the snowman on one display. The window catches the clicks, the snowman is built if he
/// isn't there, "3, 2, 1" is counted down, and after a minute, Escape or the menu, the result shows for three seconds
/// while everything else is already back to normal.
final class SnowballGame {
    let displayID: CGDirectDisplayID
    private let simulation: SnowSimulation
    private let screen: NSScreen
    /// The snow's window, brought in front of the other windows for the game.
    private let overlay: OverlayWindow
    private weak var garland: Garland?
    private let ended: () -> Void

    private enum Phase {
        case building(since: TimeInterval)
        case counting(left: Int, since: TimeInterval)
        case playing
        case finishing(until: TimeInterval)
    }

    private var phase: Phase
    private var match: SnowballMatch?
    private var input: GameInputWindow?
    private let scoreboard: Scoreboard
    private var timer: Timer?
    private var nextThrow: TimeInterval = 0
    private var previous: NSRunningApplication?

    /// By the wall clock, so a round slept through is over on waking.
    private var now: TimeInterval { Date().timeIntervalSinceReferenceDate }
    init(simulation: SnowSimulation, screen: NSScreen, overlay: OverlayWindow, displayID: CGDirectDisplayID, garland: Garland?,
         ended: @escaping () -> Void) {
        self.simulation = simulation
        self.screen = screen
        self.overlay = overlay
        self.displayID = displayID
        self.garland = garland
        self.ended = ended
        scoreboard = Scoreboard(screen: screen)
        phase = .building(since: Date().timeIntervalSinceReferenceDate)
    }

    var showsInScreenshots: Bool {
        get { scoreboard.showsInScreenshots }
        set { scoreboard.showsInScreenshots = newValue }
    }

    func start() {
        previous = NSWorkspace.shared.frontmostApplication
        overlay.behindWindows = false
        simulation.playing = true
        simulation.landed = { [weak self] in self?.landed($0) }
        if simulation.snowman?.stage != .standing { simulation.buildSnowman() }
        let input = GameInputWindow(screen: screen)
        input.onThrow = { [weak self] in self?.throwAt($0) }
        input.onEscape = { [weak self] in self?.end() }
        NSApp.activate()
        input.makeKeyAndOrderFront(nil)
        self.input = input
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Ends the round now: from Escape, the menu, or its display gone.
    func end() {
        switch phase {
        case .playing: finish()
        case .building, .counting: close()
        case .finishing: break
        }
    }

    /// Closes at once, without the result: its display is gone or changed.
    func abandon() {
        close()
    }

    /// The screen locked, slept or switched to another user: the round is over, with no snowballs piling up meanwhile.
    func setActive(_ active: Bool) {
        if !active { abandon() }
    }

    private func tick() {
        let time = now
        switch phase {
        case .building(let since):
            if simulation.snowman?.stage == .standing || time - since > 6 {
                phase = .counting(left: 3, since: time)
                scoreboard.shout("3")
            }
        case .counting(let left, let since):
            guard time - since >= 1 else { break }
            if left > 1 {
                phase = .counting(left: left - 1, since: time)
                scoreboard.shout("\(left - 1)")
            } else {
                scoreboard.shout(nil)
                match = SnowballMatch(start: time)
                nextThrow = time + SnowballMatch.opponentGap(progress: 0)
                phase = .playing
            }
        case .playing:
            guard let match else { break }
            if match.isOver(at: time) {
                finish()
                break
            }
            let left = Int(match.timeLeft(at: time).rounded(.up))
            scoreboard.show(line: tr("snowballs.score", match.player, match.opponent, left / 60, left % 60))
            if time >= nextThrow {
                snowmanThrows(progress: match.progress(at: time))
                nextThrow = time + SnowballMatch.opponentGap(progress: match.progress(at: time))
            }
        case .finishing(let until):
            if time >= until { close() }
        }
    }

    private func throwAt(_ point: CGPoint) {
        guard case .playing = phase, var match, match.mayThrow(at: now) else { return }
        self.match = match
        let target = local(point)
        simulation.launch(Flight(from: SIMD2(target.x, -20), to: target, duration: 0.4, sizes: (14, 6), mine: true))
        Sounds.shared.play(.whoosh)
        if let snowman = simulation.snowman, abs(target.x - snowman.x) < 120,
           Double.random(in: 0..<1) < SnowballMatch.dodgeChance(progress: match.progress(at: now)) {
            snowman.lean(target.x < snowman.x ? 1 : -1)
        }
    }

    private func snowmanThrows(progress: Double) {
        guard let snowman = simulation.snowman, snowman.stage == .standing else { return }
        let mouse = local(NSEvent.mouseLocation)
        let aim = mouse + SIMD2(Float.random(in: -30...30), Float.random(in: -30...30))
        snowman.windUp()
        simulation.launch(Flight(from: snowman.hand, to: aim, duration: 0.9, sizes: (7, 60), mine: false))
        Sounds.shared.play(.whoosh)
    }

    private func landed(_ flight: Flight) {
        let time = now
        if flight.mine {
            if let snowman = simulation.snowman, snowman.hit(at: flight.to) {
                match?.scorePlayer(at: time)
                for _ in 0..<6 {
                    simulation.powder(at: flight.to, velocity: SIMD2(Float.random(in: -90...90), Float.random(in: -20...120)))
                }
                Sounds.shared.play(.puff)
            } else if garland?.hit(at: global(flight.to)) == true {
            } else if simulation.knockLedge(at: flight.to) {
                Sounds.shared.play(.splat(big: false))
            } else {
                simulation.splat(at: flight.to, big: false)
                Sounds.shared.play(.splat(big: false))
            }
        } else {
            let cursor = local(NSEvent.mouseLocation)
            let hit = match?.opponentLanded(at: flight.to, cursor: cursor, time: time) ?? false
            simulation.splat(at: flight.to, big: hit)
            Sounds.shared.play(.splat(big: hit))
        }
    }

    /// The round is over: the result shows, and the rest goes back as it was at once.
    private func finish() {
        let time = now
        match?.end(at: time)
        phase = .finishing(until: time + 3)
        let outcome = match?.outcome ?? .draw
        let result = switch outcome {
        case .won: "snowballs.won"
        case .lost: "snowballs.lost"
        case .draw: "snowballs.draw"
        }
        scoreboard.shout(tr(result))
        switch outcome {
        case .won: simulation.snowman?.sulk()
        case .lost: simulation.snowman?.cheer()
        case .draw: break
        }
        release()
    }

    /// Gives back the clicks, the keyboard and the window's place.
    private func release() {
        input?.orderOut(nil)
        input = nil
        simulation.playing = false
        overlay.behindWindows = Preferences.behindWindows
        previous?.activate()
        previous = nil
    }

    private func close() {
        release()
        timer?.invalidate()
        timer = nil
        scoreboard.close()
        simulation.landed = { _ in }
        ended()
    }

    private func local(_ point: CGPoint) -> SIMD2<Float> {
        SIMD2(Float(point.x - screen.frame.minX), Float(point.y - screen.frame.minY))
    }

    private func global(_ point: SIMD2<Float>) -> CGPoint {
        CGPoint(x: CGFloat(point.x) + screen.frame.minX, y: CGFloat(point.y) + screen.frame.minY)
    }
}
