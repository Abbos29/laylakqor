import Foundation

/// Asks Open-Meteo for the weather in the chosen city every quarter of an hour. Without a city nothing is ever sent.
final class WeatherStation {
    /// The city to follow; a new one is asked about at once.
    var place: Place? {
        didSet {
            guard place != oldValue else { return }
            report = nil
            failures = 0
            timer?.invalidate()
            refresh()
        }
    }
    private(set) var report: WeatherReport?
    /// Requests in a row that brought no weather.
    private(set) var failures = 0
    var changed: () -> Void = {}

    private var timer: Timer?
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }()

    func snowfall(chosen: Snowfall, now: Date) -> Snowfall {
        place == nil ? chosen : .shown(chosen: chosen, report: report, failed: failures > 0, now: now)
    }

    func refresh() {
        guard let place else { return }
        let url = Self.url("https://api.open-meteo.com/v1/forecast", [
            "latitude": "\(place.latitude)", "longitude": "\(place.longitude)", "current": "temperature_2m,weather_code",
        ])
        Self.fetch(url) { [weak self] data in
            guard let self, self.place == place else { return }
            if let report = data.flatMap({ WeatherReport(json: $0, at: Date()) }) {
                self.report = report
                failures = 0
            } else {
                failures += 1
            }
            askAgain(in: Self.delay(afterFailures: failures))
            changed()
        }
    }

    /// Every quarter of an hour; after a failure sooner, as the network may only just be coming up.
    static func delay(afterFailures failures: Int) -> TimeInterval {
        failures == 0 ? 900 : min(900, 60 * pow(2, Double(min(failures, 10) - 1)))
    }

    private func askAgain(in delay: TimeInterval) {
        timer?.invalidate()
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in self?.refresh() }
        timer.tolerance = delay / 15
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Cities by name, or nil if the service can't be reached.
    static func find(_ name: String, in language: Language, then: @escaping ([Place]?) -> Void) {
        fetch(url("https://geocoding-api.open-meteo.com/v1/search", ["name": name, "count": "8", "language": language.rawValue])) { data in
            then(data.flatMap(Place.found))
        }
    }

    private static func url(_ address: String, _ query: [String: String]) -> URL {
        var parts = URLComponents(string: address)!
        parts.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        return parts.url!
    }

    private static func fetch(_ url: URL, then: @escaping (Data?) -> Void) {
        session.dataTask(with: url) { data, response, _ in
            let answered = (response as? HTTPURLResponse)?.statusCode == 200
            // Through the run loop, not the main queue: a dialog opened from a block on the queue would stop the snow.
            RunLoop.main.perform(inModes: [.common]) { then(answered ? data : nil) }
            CFRunLoopWakeUp(CFRunLoopGetMain())
        }.resume()
    }
}
