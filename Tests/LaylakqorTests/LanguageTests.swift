import XCTest
@testable import Laylakqor

final class LanguageTests: XCTestCase {
    func testFollowsTheSystemUnlessChosen() {
        XCTAssertEqual(Language.resolve(choice: nil, preferred: ["uz-Cyrl-UZ"]), .uz)
        XCTAssertEqual(Language.resolve(choice: nil, preferred: ["ru-US", "en-US"]), .ru)
        XCTAssertEqual(Language.resolve(choice: nil, preferred: ["kk-KZ", "uz-UZ", "en"]), .uz)
        XCTAssertEqual(Language.resolve(choice: "uz", preferred: ["ru"]), .uz)
    }

    func testFallsBackToEnglish() {
        XCTAssertEqual(Language.resolve(choice: nil, preferred: ["kk-KZ"]), .en)
        XCTAssertEqual(Language.resolve(choice: nil, preferred: []), .en)
        XCTAssertEqual(Language.resolve(choice: "xx", preferred: ["ru"]), .ru)
    }

    func testEveryLanguageHasEveryText() throws {
        let english = try texts(.en)
        XCTAssertGreaterThan(english.count, 50)
        for language in Language.allCases {
            let translated = try texts(language)
            XCTAssertEqual(Set(translated.keys).symmetricDifference(english.keys), [], "\(language)")
            for (key, text) in translated {
                XCTAssertFalse(text.trimmingCharacters(in: .whitespaces).isEmpty, "\(language) \(key)")
                XCTAssertEqual(placeholders(text), placeholders(english[key] ?? ""), "\(language) \(key)")
            }
        }
    }

    /// Every key the code asks for is there to be found.
    func testEveryTextUsedExists() throws {
        let english = try texts(.en)
        let sources = root.appendingPathComponent("Sources/Laylakqor")
        for file in try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil) where file.pathExtension == "swift" {
            let code = try String(contentsOf: file, encoding: .utf8)
            for match in code.matches(of: #/\btr\("([a-z.]+)"/#) {
                XCTAssertNotNil(english[String(match.1)], "\(file.lastPathComponent): \(match.1)")
            }
        }
    }

    func testTextsPutTogetherFromModesAndCitiesExist() throws {
        let english = try texts(.en)
        for mode in Mode.allCases {
            for part in ["mode", "piles", "melts", "windows", "clear"] { XCTAssertNotNil(english["\(part).\(mode.rawValue)"], "\(part).\(mode)") }
        }
        for place in Place.uzbekistan { XCTAssertNotNil(english["city.\(place.key ?? "")"], place.name) }
    }

    /// Uzbek letters oʻ and gʻ are written with the turned comma, not with an apostrophe.
    func testUzbekLetters() throws {
        for (key, text) in try texts(.uz) {
            XCTAssertNil(text.firstMatch(of: #/[oOgG]['’‘`ʼ]/#), "\(key): \(text)")
        }
    }

    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func texts(_ language: Language) throws -> [String: String] {
        let file = root.appendingPathComponent("Resources/\(language.rawValue).lproj/Localizable.strings")
        return try XCTUnwrap(NSDictionary(contentsOf: file) as? [String: String], "\(language)")
    }

    private func placeholders(_ text: String) -> [String] {
        text.matches(of: #/%(?:\d\$)?[d@]/#).map { String($0.0) }
    }
}
