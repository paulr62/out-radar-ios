import Foundation

enum WeatherLoader {
    static func load(places: [Place], weekend: Weekend) async throws -> [String: [String: DayForecast]] {
        let from = Weekend.key(for: weekend.date(of: weekend.days.first ?? .saturday))
        let to = Weekend.key(for: weekend.date(of: .sunday))
        var request = URLRequest(url: OpenMeteo.url(places: places, from: from, to: to))
        request.timeoutInterval = 25
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 429 { throw ForecastError.busy }
        guard status == 200 else { throw ForecastError.unreadable }
        let list = try OpenMeteo.parse(data, count: places.count)
        return Dictionary(uniqueKeysWithValues: zip(places.map(\.id), list))
    }
}
