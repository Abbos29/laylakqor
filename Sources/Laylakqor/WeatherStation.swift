import Foundation

/// Asks Open-Meteo for the weather in the chosen city every quarter of an hour. Without a city nothing is ever sent.
final class WeatherStation {
    /// The city to follow; a new one is asked about at once.
    var place: Place? {
        didSet {
            guard place != oldValue else { return }
            report = nil
            isLoading = false
            timer?.invalidate()
            timer = nil
            guard place != nil else { return }
            let timer = Timer(timeInterval: 15 * 60, repeats: true) { [weak self] _ in self?.refresh() }
            timer.tolerance = 60
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
            refresh()
        }
    }
    private(set) var report: WeatherReport?
    private(set) var isLoading = false
    var changed: () -> Void = {}

    private var timer: Timer?
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }()

    func refresh() {
        guard let place else { return }
        isLoading = true
        let url = Self.url("https://api.open-meteo.com/v1/forecast", [
            "latitude": "\(place.latitude)", "longitude": "\(place.longitude)", "current": "temperature_2m,weather_code",
        ])
        Self.fetch(url) { [weak self] data in
            guard let self, self.place == place else { return }
            isLoading = false
            if let report = data.flatMap({ WeatherReport(json: $0, at: Date()) }) { self.report = report }
            changed()
        }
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
            DispatchQueue.main.async { then(answered ? data : nil) }
        }.resume()
    }
}
