import Foundation

/// A city to take the weather of.
struct Place: Codable, Equatable {
    var name: String
    /// The region and country, telling apart cities of the same name.
    var detail: String?
    var latitude: Double
    var longitude: Double
    /// Set for the cities in the menu, whose names are translated.
    var key: String?

    var title: String { key.map { tr("city.\($0)") } ?? name }

    /// Tashkent, then the centres of the regions and Karakalpakstan.
    static let uzbekistan: [Place] = [
        ("tashkent", 41.31, 69.28), ("andijan", 40.78, 72.34), ("bukhara", 39.77, 64.42), ("fergana", 40.39, 71.78),
        ("guliston", 40.49, 68.78), ("jizzakh", 40.12, 67.84), ("namangan", 41.00, 71.67), ("navoiy", 40.10, 65.37),
        ("nukus", 42.46, 59.62), ("nurafshon", 41.04, 69.36), ("qarshi", 38.86, 65.80), ("samarkand", 39.65, 66.96),
        ("termez", 37.22, 67.28), ("urgench", 41.55, 60.63),
    ].map { Place(name: $0.0, latitude: $0.1, longitude: $0.2, key: $0.0) }

    /// The places in a search answer; nil if it isn't one.
    static func found(in json: Data) -> [Place]? {
        guard let answer = try? JSONSerialization.jsonObject(with: json) as? [String: Any] else { return nil }
        return (answer["results"] as? [[String: Any]] ?? []).compactMap { result in
            guard let name = result["name"] as? String, let latitude = result["latitude"] as? Double,
                  let longitude = result["longitude"] as? Double else { return nil }
            let detail = [result["admin1"], result["country"]].compactMap { $0 as? String }.joined(separator: ", ")
            return Place(name: name, detail: detail.isEmpty ? nil : detail, latitude: latitude, longitude: longitude)
        }
    }
}

struct WeatherReport: Equatable {
    var temperature: Double
    /// The WMO code of the weather.
    var code: Int
    var at: Date

    init(temperature: Double, code: Int, at: Date) {
        self.temperature = temperature
        self.code = code
        self.at = at
    }

    init?(json: Data, at date: Date) {
        guard let answer = try? JSONSerialization.jsonObject(with: json) as? [String: Any], let current = answer["current"] as? [String: Any],
              let temperature = current["temperature_2m"] as? Double, let code = current["weather_code"] as? Int else { return nil }
        self.init(temperature: temperature, code: code, at: date)
    }

    var snowfall: Snowfall {
        switch code {
        case 71, 77, 85: .light
        case 73: .steady
        case 75, 86: .heavy
        default: .off
        }
    }

    func isFresh(at now: Date) -> Bool { now.timeIntervalSince(at) <= 3600 }
}

extension Snowfall {
    /// The snowfall while a city's weather is followed: as outside, and until the first answer comes, as last known.
    /// The chosen one only fills in when the weather can't be had.
    static func shown(chosen: Snowfall, report: WeatherReport?, failed: Bool, now: Date) -> Snowfall {
        if let report, report.isFresh(at: now) || !failed { return report.snowfall }
        return failed ? chosen : .off
    }
}
