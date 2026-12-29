import Foundation

/// Made-up weather for the simulator screenshots. Only used with the -demo launch argument.
enum Demo {
    /// "-demo -show bottom" opens a particular view: bottom, going, place, settings or nomap.
    static func showing(_ name: String) -> Bool {
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-demo") && args.contains(name)
    }

    static var state: SavedState {
        var s = SavedState()
        s.prefs.home = Coordinate(lat: 54.597, lon: -5.930)
        s.prefs.homeName = "Belfast"
        s.visits = [
            Visit(placeID: "mount-stewart", date: .now.addingTimeInterval(-20 * 86_400), stars: 5, note: "Lake walk, then soup."),
            Visit(placeID: "portstewart-strand", date: .now.addingTimeInterval(-55 * 86_400), stars: 4),
        ]
        return s
    }

    static func forecasts(places: [Place], weekend: Weekend) -> [String: [String: DayForecast]] {
        var out: [String: [String: DayForecast]] = [:]
        for place in places {
            for day in WeekendDay.allCases {
                let key = Weekend.key(for: weekend.date(of: day))
                let luck = Planner.shuffle(place.area + day.rawValue)
                let hours = (0..<24).map { h in
                    let wet = Double(h) > 9 + luck * 14
                    return HourWeather(hour: h, temp: 6 + luck * 4 + (h > 9 && h < 16 ? 2 : 0), feels: 5 + luck * 4,
                                       rainChance: wet ? 70 : 8, rain: wet ? 0.6 : 0, code: wet ? 61 : (h % 3 == 0 ? 2 : 1),
                                       gust: 10 + (1 - luck) * 22)
                }
                out[place.id, default: [:]][key] = DayForecast(key: key, hours: hours, sunset: 16.2)
            }
        }
        return out
    }
}
