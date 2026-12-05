import AppKit
import QuartzCore

/// The last ten seconds of the year and the greeting, large in the middle of every display.
final class Countdown {
    private var windows: [OverlayWindow] = []
    private var shown: NewYear.Moment?

    func show(_ moment: NewYear.Moment?) {
        guard moment != shown else { return }
        shown = moment
        guard let moment else {
            windows.forEach { $0.orderOut(nil) }
            windows = []
            return
        }
        if windows.isEmpty { windows = NSScreen.screens.map(Self.makeWindow) }
        for window in windows {
            guard let view = window.contentView else { continue }
            let text = Self.text(moment, in: view.bounds.size)
            view.layer?.sublayers = [text]
            guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { continue }
            let pop = CASpringAnimation(keyPath: "transform.scale")
            pop.fromValue = 1.35
            pop.toValue = 1
            pop.damping = 14
            pop.duration = pop.settlingDuration
            text.add(pop, forKey: "pop")
        }
    }

    private static func makeWindow(on screen: NSScreen) -> OverlayWindow {
        let window = OverlayWindow(screen: screen)
        window.showsInScreenshots = Preferences.showInScreenshots
        let view = NSView(frame: CGRect(origin: .zero, size: screen.frame.size))
        view.wantsLayer = true
        window.contentView = view
        window.orderFrontRegardless()
        return window
    }

    static func text(_ moment: NewYear.Moment, in size: CGSize) -> CALayer {
        switch moment {
        case .count(let seconds): text("\(seconds)", height: size.height * 0.36, in: size)
        case .greeting: text(tr("greeting"), height: min(size.height * 0.14, size.width * 0.075), in: size)
        }
    }

    /// `string` in white, outlined and shadowed in night blue, `height` points tall, in the middle of `size`.
    static func text(_ string: String, height: CGFloat, in size: CGSize) -> CALayer {
        let system = NSFont.systemFont(ofSize: height, weight: .heavy)
        let font = system.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: height) } ?? system
        let night = NSColor(srgbRed: 0.05, green: 0.12, blue: 0.35, alpha: 1)
        // Outlined, to be readable over anything, white windows included.
        let text = NSAttributedString(string: string, attributes: [
            .font: font, .foregroundColor: NSColor.white, .strokeColor: night, .strokeWidth: -2.5,
        ])
        let bounds = text.size()

        let layer = CATextLayer()
        layer.string = text
        layer.alignmentMode = .center
        layer.contentsScale = 2
        layer.bounds = CGRect(x: 0, y: 0, width: ceil(bounds.width) + 40, height: ceil(bounds.height))
        layer.position = CGPoint(x: size.width / 2, y: size.height / 2)
        layer.shadowColor = night.cgColor
        layer.shadowOpacity = 0.9
        layer.shadowRadius = height * 0.09
        layer.shadowOffset = .zero
        return layer
    }
}
