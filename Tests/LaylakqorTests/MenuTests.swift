import AppKit
import XCTest
@testable import Laylakqor

final class MenuTests: XCTestCase {
    private var saved: String?

    override func setUp() {
        saved = Preferences.language
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        Language.bundle = Bundle(url: root.appendingPathComponent("Resources"))!
    }

    override func tearDown() { Preferences.language = saved }

    private func titles(_ app: AppDelegate) -> [String] {
        let menu = NSMenu()
        app.menuNeedsUpdate(menu)
        return menu.items.flatMap { [$0.title] + ($0.submenu?.items.map { "    " + $0.title } ?? []) }
    }

    func testTheMenuSpeaksTheChosenLanguageAtOnce() {
        let app = AppDelegate()
        for (language, quit) in [(Language.uz, "Chiqish"), (.ru, "Выйти"), (.en, "Quit")] {
            Preferences.language = language.rawValue
            let titles = titles(app)
            XCTAssertEqual(titles.last, quit)
            // Nothing is left untranslated: keys are lowercase words with dots.
            XCTAssertEqual(titles.filter { $0.contains(#/^\s*[a-z]+(\.[a-z]+)+$/#) }, [])
        }
    }

    func testDegreesHaveARealMinusSign() {
        XCTAssertEqual([-1.4, -0.4, 0.4, 5].map(AppDelegate.degrees), ["−1°", "0°", "0°", "+5°"])
    }

    func testTheSnowballsAreOfferedInTheSnow() {
        Preferences.language = Language.ru.rawValue
        XCTAssertTrue(titles(AppDelegate()).contains("Снежки"))
    }
}
