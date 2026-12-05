import AppKit

/// Catches the clicks of a game of snowballs on one display, so none reaches a window or the Dock under it. The menu bar
/// is left out and stays clickable. Escape ends the game.
final class GameInputWindow: NSWindow {
    /// A click, in screen coordinates.
    var onThrow: (CGPoint) -> Void = { _ in }
    var onEscape: () -> Void = {}

    init(screen: NSScreen) {
        let frame = CGRect(x: screen.frame.minX, y: screen.frame.minY, width: screen.frame.width, height: screen.visibleFrame.maxY - screen.frame.minY)
        super.init(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        // All but invisible, but not see-through to clicks.
        backgroundColor = NSColor(white: 0, alpha: 0.001)
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
        hasShadow = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        level = .statusBar
        sharingType = .none
        let view = CursorView(frame: CGRect(origin: .zero, size: frame.size))
        view.autoresizingMask = [.width, .height]
        contentView = view
        setFrame(frame, display: false)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    override func mouseDown(with event: NSEvent) {
        onThrow(CGPoint(x: frame.minX + event.locationInWindow.x, y: frame.minY + event.locationInWindow.y))
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { onEscape() }
    }

    /// Shows the snowball with its sight wherever the pointer is over the game.
    private final class CursorView: NSView {
        private static let cursor: NSCursor = {
            let size = Pictures.size(of: .snowballCursor)
            guard let image = Pictures.draw(.snowballCursor, scale: 2)?.makeImage() else { return .crosshair }
            return NSCursor(image: NSImage(cgImage: image, size: size), hotSpot: NSPoint(x: size.width / 2, y: size.height / 2))
        }()

        override func resetCursorRects() {
            addCursorRect(bounds, cursor: Self.cursor)
        }

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }
}
