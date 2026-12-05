import AppKit
import XCTest
@testable import Laylakqor

final class GameTests: XCTestCase {
    func testEscapeAndClicksReachTheGame() throws {
        let window = GameInputWindow(screen: try XCTUnwrap(NSScreen.main))
        var escaped = false
        var thrown: CGPoint?
        window.onEscape = { escaped = true }
        window.onThrow = { thrown = $0 }
        let escape = try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
            context: nil, characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53
        ))
        window.keyDown(with: escape)
        XCTAssertTrue(escaped)
        let click = try XCTUnwrap(NSEvent.mouseEvent(
            with: .leftMouseDown, location: NSPoint(x: 300, y: 200), modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        ))
        window.mouseDown(with: click)
        let point = try XCTUnwrap(thrown)
        XCTAssertEqual(point.x, window.frame.minX + 300, accuracy: 0.5)
        XCTAssertEqual(point.y, window.frame.minY + 200, accuracy: 0.5)
        window.close()
    }

    func testTheMenuBarStaysClickable() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        let window = GameInputWindow(screen: screen)
        XCTAssertEqual(window.frame.maxY, screen.visibleFrame.maxY, accuracy: 0.5)
        XCTAssertEqual(window.frame.minY, screen.frame.minY, accuracy: 0.5)
        XCTAssertFalse(window.ignoresMouseEvents)
        window.close()
    }

    func testSnowballsOnlyInSnowAndNotDuringFocus() {
        XCTAssertTrue(AppDelegate.offersSnowballs(mode: .snow, focusing: false))
        XCTAssertFalse(AppDelegate.offersSnowballs(mode: .snow, focusing: true))
        XCTAssertFalse(AppDelegate.offersSnowballs(mode: .autumn, focusing: false))
        XCTAssertFalse(AppDelegate.offersSnowballs(mode: .navruz, focusing: false))
    }

    func testLockingTheScreenEndsTheRound() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        var ended = false
        let game = SnowballGame(simulation: SnowSimulation(width: 400, height: 300, snowfall: .off), screen: screen,
                                overlay: OverlayWindow(screen: screen), displayID: 1, garland: nil) { ended = true }
        game.setActive(false)
        XCTAssertTrue(ended)
    }
}
