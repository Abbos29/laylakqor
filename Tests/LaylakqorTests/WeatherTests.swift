import XCTest
@testable import Laylakqor

final class WeatherTests: XCTestCase {
    private let now = date(2026, 12, 5)

    private func report(code: Int, minutesAgo: Double = 0) -> WeatherReport {
        WeatherReport(temperature: -1, code: code, at: now - minutesAgo * 60)
    }

    func testSnowFallsAsHardAsOutside() {
        for code in [71, 77, 85] { XCTAssertEqual(report(code: code).snowfall, .light) }
        XCTAssertEqual(report(code: 73).snowfall, .steady)
        for code in [75, 86] { XCTAssertEqual(report(code: code).snowfall, .heavy) }
        for code in [0, 3, 45, 61, 95] { XCTAssertEqual(report(code: code).snowfall, .off) }
    }

    private func shown(_ report: WeatherReport?, failed: Bool) -> Snowfall {
        .shown(chosen: .heavy, report: report, failed: failed, now: now)
    }

    func testWithoutAnAnswerAReportHoldsForAnHour() {
        XCTAssertEqual(shown(report(code: 71, minutesAgo: 59), failed: true), .light)
        XCTAssertEqual(shown(report(code: 71, minutesAgo: 61), failed: true), .heavy)
        XCTAssertEqual(shown(nil, failed: true), .heavy)
    }

    /// At launch and after a night's sleep no snow of its own falls before the answer comes.
    func testWaitsForTheFirstAnswerWithTheLastKnownWeather() {
        XCTAssertEqual(shown(nil, failed: false), .off)
        XCTAssertEqual(shown(report(code: 3, minutesAgo: 600), failed: false), .off)
        XCTAssertEqual(shown(report(code: 71, minutesAgo: 600), failed: false), .light)
    }

    func testAsksAgainSoonAfterAFailureAndThenLessOften() {
        XCTAssertEqual((1...6).map(WeatherStation.delay), [60, 120, 240, 480, 900, 900])
        XCTAssertEqual(WeatherStation.delay(afterFailures: 0), 900)
        XCTAssertEqual(WeatherStation.delay(afterFailures: 5000), 900)
    }

    func testReadsTheServicesAnswer() throws {
        let answer = #"{"latitude":41.2,"current":{"time":"2026-12-04T18:45","interval":900,"temperature_2m":-0.9,"weather_code":73}}"#
        let report = try XCTUnwrap(WeatherReport(json: Data(answer.utf8), at: now))
        XCTAssertEqual(report, WeatherReport(temperature: -0.9, code: 73, at: now))
    }

    func testIgnoresAnswersItCantRead() {
        for answer in ["", "{}", "<html>502</html>", #"{"current":{"temperature_2m":null,"weather_code":73}}"#, #"{"error":true,"reason":"limit"}"#] {
            XCTAssertNil(WeatherReport(json: Data(answer.utf8), at: now), answer)
        }
    }

    func testReadsFoundPlaces() {
        let answer = #"{"results":[{"name":"Toshkent","latitude":41.26,"longitude":69.21,"country":"O‘zbekiston","admin1":"Toshkent Shahri"},{"name":"Nowhere"}]}"#
        XCTAssertEqual(Place.found(in: Data(answer.utf8)), [Place(name: "Toshkent", detail: "Toshkent Shahri, O‘zbekiston", latitude: 41.26, longitude: 69.21)])
        XCTAssertEqual(Place.found(in: Data(#"{"generationtime_ms":0.4}"#.utf8)), [])
        XCTAssertNil(Place.found(in: Data("<html>".utf8)))
    }

    func testOffersEveryRegionOfUzbekistan() {
        XCTAssertEqual(Place.uzbekistan.count, 14)
        XCTAssertEqual(Place.uzbekistan.first?.key, "tashkent")
        for place in Place.uzbekistan {
            XCTAssertTrue((37...44).contains(place.latitude) && (56...73).contains(place.longitude), place.name)
        }
    }
}
