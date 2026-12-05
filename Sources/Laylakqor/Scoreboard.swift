import AppKit
import QuartzCore

/// The score and the time left at the top of the game's display, and the big "3, 2, 1" and the result in its middle,
/// in the countdown's style.
final class Scoreboard {
    private let window: OverlayWindow
    private let view = NSView()
    private var line: CALayer?
    private var big: CALayer?
    private var lineText = ""

    init(screen: NSScreen) {
        window = OverlayWindow(screen: screen)
        window.showsInScreenshots = Preferences.showInScreenshots
        view.frame = CGRect(origin: .zero, size: screen.frame.size)
        view.wantsLayer = true
        window.contentView = view
        window.orderFrontRegardless()
    }

    var showsInScreenshots: Bool {
        get { window.showsInScreenshots }
        set { window.showsInScreenshots = newValue }
    }

    /// The score line, under the menu bar.
    func show(line text: String) {
        guard text != lineText else { return }
        lineText = text
        let size = view.bounds.size
        let layer = Countdown.text(text, height: 26, in: size)
        let menuBar = (window.screen ?? NSScreen.main).map { $0.frame.maxY - $0.visibleFrame.maxY } ?? 24
        layer.position = CGPoint(x: size.width / 2, y: size.height - menuBar - 70)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        line?.removeFromSuperlayer()
        view.layer?.addSublayer(layer)
        CATransaction.commit()
        line = layer
    }

    /// Large in the middle: a count, or the result; nil clears it.
    func shout(_ text: String?) {
        big?.removeFromSuperlayer()
        big = nil
        guard let text else { return }
        let size = view.bounds.size
        let height = text.count <= 2 ? size.height * 0.3 : min(size.height * 0.12, size.width * 0.07)
        let layer = Countdown.text(text, height: height, in: size)
        view.layer?.addSublayer(layer)
        big = layer
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let pop = CASpringAnimation(keyPath: "transform.scale")
        pop.fromValue = 1.35
        pop.toValue = 1
        pop.damping = 14
        pop.duration = pop.settlingDuration
        layer.add(pop, forKey: "pop")
    }

    func close() {
        window.orderOut(nil)
    }
}
