import Foundation

struct HourWeather: Codable, Hashable, Identifiable {
    let hour: Int
    let temp: Double
    let feels: Double
    let rainChance: Double
    let rain: Double
    let code: Int
    let gust: Double
    var id: Int { hour }
}

struct DayForecast: Codable, Hashable {
    /// "2027-01-02"
    let key: String
    let hours: [HourWeather]
    /// Hours after midnight, so 16.25 is a quarter past four.
    let sunset: Double

    /// The part of the day you'd be out for.
    var daytime: [HourWeather] {
        let end = max(13, min(17, Int(sunset.rounded(.up))))
        return hours.filter { $0.hour >= 10 && $0.hour < end }
    }

    var daylightFromTen: Double { max(0, sunset - 10) }
}

enum ForecastError: Error { case unreadable, busy }

/// Reads Open-Meteo's answer for one or many places.
enum OpenMeteo {
    static func url(places: [Place], from: String, to: String) -> URL {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            .init(name: "latitude", value: places.map { String(format: "%.3f", $0.lat) }.joined(separator: ",")),
            .init(name: "longitude", value: places.map { String(format: "%.3f", $0.lon) }.joined(separator: ",")),
            .init(name: "hourly", value: "temperature_2m,apparent_temperature,precipitation_probability,precipitation,weather_code,wind_gusts_10m"),
            .init(name: "daily", value: "sunset"),
            .init(name: "timezone", value: "Europe/London"),
            .init(name: "wind_speed_unit", value: "mph"),
            .init(name: "start_date", value: from),
            .init(name: "end_date", value: to),
        ]
        return c.url!
    }

    private struct Response: Decodable {
        struct Hourly: Decodable {
            let time: [String]
            let temperature_2m: [Double?]
            let apparent_temperature: [Double?]
            let precipitation_probability: [Double?]
            let precipitation: [Double?]
            let weather_code: [Double?]
            let wind_gusts_10m: [Double?]
        }
        struct Daily: Decodable {
            let time: [String]
            let sunset: [String]
        }
        let hourly: Hourly
        let daily: Daily
    }

    /// One dictionary per place, in the order asked for, keyed by date.
    static func parse(_ data: Data, count: Int) throws -> [[String: DayForecast]] {
        let decoder = JSONDecoder()
        let list: [Response]
        if let many = try? decoder.decode([Response].self, from: data) {
            list = many
        } else if let one = try? decoder.decode(Response.self, from: data) {
            list = [one]
        } else {
            throw ForecastError.unreadable
        }
        guard list.count == count else { throw ForecastError.unreadable }
        return list.map(days)
    }

    private static func days(_ r: Response) -> [String: DayForecast] {
        var hours: [String: [HourWeather]] = [:]
        let h = r.hourly
        for (i, t) in h.time.enumerated() {
            // Missing numbers are skipped, never guessed.
            guard let hour = clock(t).map({ Int($0) }),
                  let temp = at(h.temperature_2m, i),
                  let rain = at(h.precipitation, i),
                  let code = at(h.weather_code, i),
                  let gust = at(h.wind_gusts_10m, i) else { continue }
            hours[String(t.prefix(10)), default: []].append(HourWeather(
                hour: hour, temp: temp,
                feels: at(h.apparent_temperature, i) ?? temp,
                rainChance: at(h.precipitation_probability, i) ?? (rain > 0.1 ? 70 : 10),
                rain: rain, code: Int(code), gust: gust))
        }
        var out: [String: DayForecast] = [:]
        for (i, day) in r.daily.time.enumerated() {
            guard let list = hours[day], i < r.daily.sunset.count,
                  let sunset = clock(r.daily.sunset[i]) else { continue }
            let f = DayForecast(key: day, hours: list, sunset: sunset)
            if !f.daytime.isEmpty { out[day] = f }
        }
        return out
    }

    private static func at(_ a: [Double?], _ i: Int) -> Double? { i < a.count ? a[i] : nil }

    /// "2027-01-02T16:15" to 16.25
    private static func clock(_ s: String) -> Double? {
        let parts = s.split(separator: "T").last?.split(separator: ":") ?? []
        guard s.contains("T"), parts.count >= 2, let h = Double(parts[0]), let m = Double(parts[1]) else { return nil }
        return h + m / 60
    }
}

enum WeatherWords {
    static func symbol(_ code: Int, wet: Bool = false) -> String {
        switch code {
        case 0, 1: "sun.max.fill"
        case 2: "cloud.sun.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51...57: "cloud.drizzle.fill"
        case 61...67, 80...82: "cloud.rain.fill"
        case 71...77, 85, 86: "cloud.snow.fill"
        case 95...99: "cloud.bolt.rain.fill"
        default: "cloud.fill"
        }
    }

    static func name(_ code: Int) -> String {
        switch code {
        case 0: "Clear"
        case 1: "Mostly sunny"
        case 2: "Some cloud"
        case 3: "Cloudy"
        case 45, 48: "Fog"
        case 51...57: "Drizzle"
        case 61...67: "Rain"
        case 71...77, 85, 86: "Snow"
        case 80...82: "Showers"
        case 95...99: "Thunder"
        default: "Cloudy"
        }
    }

    static func clock(_ hour: Int) -> String {
        if hour == 12 { return "noon" }
        return hour < 12 ? "\(hour)am" : "\(hour - 12)pm"
    }

    static func clock(_ hours: Double) -> String {
        let total = Int((hours * 60).rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private static func isWet(_ h: HourWeather) -> Bool { h.rain >= 0.2 || h.rainChance >= 55 }

    /// A short plain sentence, for example "Dry until 2pm, 8° with a light breeze".
    static func summary(_ f: DayForecast) -> String {
        let day = f.daytime
        guard let first = day.first, let last = day.last else { return "No forecast yet" }
        let wet = day.filter(isWet)
        let rain: String
        if wet.isEmpty {
            rain = day.filter { $0.code <= 2 }.count * 2 >= day.count ? "Dry with some sun" : "Dry"
        } else if wet.count == day.count {
            rain = "Wet all day"
        } else if let start = wet.first, wet.count == last.hour - start.hour + 1 {
            rain = "Dry until \(clock(start.hour))"
        } else if let end = wet.last, wet.count == end.hour - first.hour + 1 {
            rain = "Dry from \(clock(end.hour + 1))"
        } else {
            rain = "A few showers"
        }
        let top = Int((day.map(\.temp).max() ?? 0).rounded())
        let gust = day.map(\.gust).max() ?? 0
        let wind = switch gust {
        case ..<20: "light wind"
        case ..<32: "a bit breezy"
        case ..<45: "windy"
        default: "very windy"
        }
        return "\(rain), \(top)°, \(wind)"
    }
}
