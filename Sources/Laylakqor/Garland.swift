import AppKit
import QuartzCore

/// The New Year garland on one display: lights on a wire along the bottom of the menu bar, in the colours of Uzbek
/// atlas silk. It pales around the cursor, so the buttons of the windows under it can be seen. The bulbs swing where the
/// cursor knocks them, and a sweep along them rings like glass baubles.
final class Garland {
    let window: OverlayWindow
    private let view = NSView()
    /// The garland with a hole that follows the cursor.
    private let hole = CAGradientLayer()
    private var monitor: Any?
    private var bulbs: [CALayer] = []
    private var physics = GarlandPhysics(caps: [])
    /// Where the cursor was last seen on the strip, and when, by the events' clock.
    private var lastCursor: (point: CGPoint, time: TimeInterval)?
    private var ticker: Timer?
    private var tickedAt: CFTimeInterval = 0
    private var still: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    private static let height: CGFloat = 52
    private static let holeRadius: CGFloat = 130
    static let colors = [
        NSColor(srgbRed: 1, green: 0.78, blue: 0.16, alpha: 1), NSColor(srgbRed: 0.14, green: 0.72, blue: 0.42, alpha: 1),
        NSColor(srgbRed: 0.94, green: 0.2, blue: 0.3, alpha: 1), NSColor(srgbRed: 0.2, green: 0.5, blue: 0.96, alpha: 1),
        NSColor(srgbRed: 1, green: 0.96, blue: 0.86, alpha: 1),
    ]

    init(screen: NSScreen) {
        window = OverlayWindow(screen: screen)
        view.wantsLayer = true
        window.contentView = view
        window.behindWindows = Preferences.behindWindows
        window.showsInScreenshots = Preferences.showInScreenshots
        fit(to: screen)
        window.orderFrontRegardless()
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] event in
            self?.followCursor()
            // A window dragged along under it swings the bulbs but doesn't ring them.
            self?.cursorMoved(at: event.timestamp, rings: event.type == .mouseMoved)
        }
    }

    func fit(to screen: NSScreen) {
        let frame = CGRect(x: screen.frame.minX, y: screen.visibleFrame.maxY - Self.height, width: screen.frame.width, height: Self.height)
        guard frame != window.frame || view.layer?.sublayers == nil else { return }
        window.setFrame(frame, display: false)
        view.frame = CGRect(origin: .zero, size: frame.size)
        let lights = Self.lights(width: frame.width, scale: screen.backingScaleFactor, still: still)
        view.layer?.sublayers = [lights.layer]
        bulbs = lights.bulbs
        physics = GarlandPhysics(caps: lights.caps)
        stopTicking()
        let side = frame.width * 2 + Self.holeRadius * 2
        hole.type = .radial
        // Pale enough for the buttons under it to read, but its bulbs can still be seen swinging.
        hole.colors = [NSColor(white: 0, alpha: 0.35).cgColor, NSColor(white: 0, alpha: 0.45).cgColor, NSColor.black.cgColor]
        hole.locations = [0, 0.4, 1]
        hole.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        hole.startPoint = CGPoint(x: 0.5, y: 0.5)
        hole.endPoint = CGPoint(x: 0.5 + Self.holeRadius / side, y: 0.5 + Self.holeRadius / side)
        view.layer?.mask = hole
        followCursor()
    }

    func close() {
        monitor.map(NSEvent.removeMonitor)
        monitor = nil
        stopTicking()
        window.orderOut(nil)
    }

    /// A snowball striking the garland at `point`, in screen coordinates: the bulb nearest it swings and rings.
    func hit(at point: CGPoint) -> Bool {
        let local = CGPoint(x: point.x - window.frame.minX, y: point.y - window.frame.minY)
        let nearest = bulbs.indices.min { distance(physics.glass($0), local) < distance(physics.glass($1), local) }
        guard let bulb = nearest, distance(physics.glass(bulb), local) <= 16 else { return false }
        physics.knock(bulb, speed: 1500, direction: Bool.random() ? 1 : -1)
        ring(bulb, loudness: 1)
        startTicking()
        return true
    }

    private func cursorMoved(at time: TimeInterval, rings: Bool) {
        let mouse = NSEvent.mouseLocation
        let point = CGPoint(x: mouse.x - window.frame.minX, y: mouse.y - window.frame.minY)
        defer { lastCursor = (point, time) }
        // Only a move that comes near the strip can touch a bulb; one after a long pause starts afresh.
        guard let last = lastCursor, time - last.time < 0.1 else { return }
        let margin = GarlandPhysics.reach + 10
        guard max(point.y, last.point.y) > -margin, min(point.y, last.point.y) < Self.height + margin else { return }
        let touches = physics.move(from: last.point, to: point, dt: max(time - last.time, 1.0 / 240), at: time, rings: rings)
        for touch in touches where touch.chimes {
            ring(touch.bulb, loudness: Float(min(1, touch.speed / 1500)))
        }
        if !touches.isEmpty { startTicking() }
    }

    private func ring(_ bulb: Int, loudness: Float) {
        Sounds.shared.play(.chime(frequency: GarlandPhysics.note(bulb), loudness: loudness))
        guard still, let glow = bulbs[bulb].sublayers?.first else { return }
        // With motion reduced it doesn't swing: its glow flares for a moment instead.
        let flare = CABasicAnimation(keyPath: "transform.scale")
        flare.fromValue = 1.6
        flare.toValue = 1
        flare.duration = 0.4
        glow.add(flare, forKey: "flare")
    }

    /// Swings the bulbs frame by frame while any moves; once all hang still nothing more is done.
    private func startTicking() {
        guard !still, ticker == nil else { return }
        tickedAt = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func stopTicking() {
        ticker?.invalidate()
        ticker = nil
    }

    private func tick() {
        let now = CACurrentMediaTime()
        physics.step(dt: now - tickedAt)
        tickedAt = now
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (bulb, angle) in zip(bulbs, physics.angles) { bulb.setAffineTransform(CGAffineTransform(rotationAngle: angle)) }
        CATransaction.commit()
        if physics.isStill {
            stopTicking()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            bulbs.forEach { $0.setAffineTransform(.identity) }
            CATransaction.commit()
        }
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

    private func followCursor() {
        let mouse = NSEvent.mouseLocation
        // Away from the garland the hole waits past its end.
        let near = window.frame.insetBy(dx: -Self.holeRadius, dy: -Self.holeRadius).contains(mouse)
        let position = near ? CGPoint(x: mouse.x - window.frame.minX, y: mouse.y - window.frame.minY) : CGPoint(x: -Self.holeRadius, y: 0)
        guard hole.position != position else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        hole.position = position
        CATransaction.commit()
    }

    /// The wire and its bulbs, hanging from the top of a strip `width` wide, with each bulb and where it hangs on the wire.
    static func lights(width: CGFloat, scale: CGFloat, still: Bool) -> (layer: CALayer, bulbs: [CALayer], caps: [CGPoint]) {
        let garland = CALayer()
        garland.frame = CGRect(x: 0, y: 0, width: width, height: height)
        let swags = max(1, (width / 210).rounded())
        let span = width / swags
        func hang(_ x: CGFloat) -> CGFloat {
            let t = (x / span).truncatingRemainder(dividingBy: 1) * 2 - 1
            return height - 1 - 17 * (1 - t * t)
        }

        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: hang(0)))
        for x in stride(from: CGFloat(0), through: width, by: 4) { path.addLine(to: CGPoint(x: x, y: hang(x))) }
        let wire = CAShapeLayer()
        wire.path = path
        wire.fillColor = nil
        wire.strokeColor = NSColor(srgbRed: 0.1, green: 0.22, blue: 0.15, alpha: 0.9).cgColor
        wire.lineWidth = 1.4
        wire.contentsScale = scale
        garland.addSublayer(wire)

        let count = Int(swags) * 6
        var bulbs: [CALayer] = []
        var caps: [CGPoint] = []
        for k in 0..<count {
            let x = (CGFloat(k) + 0.5) * width / CGFloat(count)
            let bulb = bulb(color: colors[k % colors.count], scale: scale)
            bulb.position = CGPoint(x: x, y: hang(x))
            if !still { twinkle(bulb, after: Double(k % colors.count) * 0.9 + Double(k % 7) * 0.23) }
            garland.addSublayer(bulb)
            bulbs.append(bulb)
            caps.append(bulb.position)
        }
        return (garland, bulbs, caps)
    }

    private static func bulb(color: NSColor, scale: CGFloat) -> CALayer {
        let bulb = CALayer()
        bulb.bounds = CGRect(x: 0, y: 0, width: 36, height: 36)
        // Hangs from its cap, which sits on the wire.
        bulb.anchorPoint = CGPoint(x: 0.5, y: 0.75)

        let glow = CAGradientLayer()
        glow.type = .radial
        glow.frame = bulb.bounds
        glow.colors = [color.withAlphaComponent(0.6).cgColor, color.withAlphaComponent(0.18).cgColor, color.withAlphaComponent(0).cgColor]
        glow.locations = [0, 0.45, 1]
        glow.startPoint = CGPoint(x: 0.5, y: 0.5)
        glow.endPoint = CGPoint(x: 1, y: 1)
        bulb.addSublayer(glow)

        let glass = CAShapeLayer()
        glass.path = CGPath(ellipseIn: CGRect(x: 14.2, y: 12.5, width: 7.6, height: 11.5), transform: nil)
        glass.fillColor = (color.blended(withFraction: 0.18, of: .white) ?? color).cgColor
        glass.contentsScale = scale
        bulb.addSublayer(glass)

        let shine = CAShapeLayer()
        shine.path = CGPath(ellipseIn: CGRect(x: 15.8, y: 16, width: 2.2, height: 4.6), transform: nil)
        shine.fillColor = NSColor(white: 1, alpha: 0.75).cgColor
        shine.contentsScale = scale
        bulb.addSublayer(shine)

        let cap = CAShapeLayer()
        cap.path = CGPath(roundedRect: CGRect(x: 15.8, y: 23, width: 4.4, height: 4.5), cornerWidth: 1, cornerHeight: 1, transform: nil)
        cap.fillColor = NSColor(srgbRed: 0.1, green: 0.22, blue: 0.15, alpha: 1).cgColor
        cap.contentsScale = scale
        bulb.addSublayer(cap)
        return bulb
    }

    private static func twinkle(_ bulb: CALayer, after delay: Double) {
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0.45
        fade.duration = 2.3
        fade.timeOffset = delay
        fade.autoreverses = true
        fade.repeatCount = .infinity
        fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        fade.isRemovedOnCompletion = false
        // Slow enough that a few frames a second look smooth.
        fade.preferredFrameRateRange = CAFrameRateRange(minimum: 8, maximum: 15, preferred: 10)
        bulb.add(fade, forKey: "twinkle")
    }
}
