import Foundation

struct Preferences: Codable, Equatable {
    var home: Coordinate?
    var homeName = ""
    var maxDrive = 75
    var days: Set<WeekendDay> = [.saturday, .sunday]
    var withKids = false
    var withDog = false
    var freeOnly = false
    var gentleOnly = false
    /// Empty means anything goes.
    var likes: Set<PlaceKind> = []
    var thursdayNudge = false

    /// At least one day always stays on.
    var saturday: Bool {
        get { days.contains(.saturday) }
        set { set(.saturday, newValue) }
    }
    var sunday: Bool {
        get { days.contains(.sunday) }
        set { set(.sunday, newValue) }
    }
    private mutating func set(_ day: WeekendDay, _ on: Bool) {
        if on { days.insert(day) } else if days.count > 1 { days.remove(day) }
    }
}

struct Visit: Codable, Identifiable, Hashable {
    var id = UUID()
    let placeID: String
    let date: Date
    /// 1 to 5, or 0 when not rated.
    var stars = 0
    var note = ""
}

struct Suggestion: Identifiable, Hashable {
    let place: Place
    let day: WeekendDay
    let forecast: DayForecast
    let weather: Double
    let score: Double
    let drive: Int
    var id: String { "\(place.id)-\(day.rawValue)" }
}

/// Chooses the trip. Pure logic, so the same inputs always give the same answer.
enum Planner {

    /// 0 to 100 for how good the day would be at this place.
    static func weatherScore(_ place: Place, _ f: DayForecast) -> Double {
        let day = f.daytime
        guard !day.isEmpty else { return 0 }
        let chance = day.map(\.rainChance).reduce(0, +) / Double(day.count)
        let mm = day.map(\.rain).reduce(0, +)
        let gust = day.map(\.gust).max() ?? 0
        let feels = day.map(\.feels).reduce(0, +) / Double(day.count)
        let sunny = Double(day.filter { $0.code <= 2 }.count) / Double(day.count)
        let foggy = Double(day.filter { $0.code == 45 || $0.code == 48 }.count) / Double(day.count)

        var s = 90.0
        s -= chance * 0.4
        s -= min(35, mm * 6)
        s -= min(50, max(0, gust - [42.0, 34, 27][min(2, max(0, place.exposure))]) * 2)
        s -= min(25, max(0, 4 - feels) * 2.5)
        s += sunny * 10
        s -= foggy * (place.exposure == 2 ? 30 : 10)
        s = min(100, max(0, s))

        // Indoors stays steady, and gets a little more appealing as the weather gets worse.
        return place.indoor ? 52 + (100 - s) * 0.18 : s
    }

    /// Reasons not to send anyone there at all that day.
    static func isUnsafe(_ place: Place, _ f: DayForecast) -> Bool {
        guard !place.indoor else { return false }
        let day = f.daytime
        let gust = day.map(\.gust).max() ?? 0
        if gust >= [55.0, 50, 45][min(2, max(0, place.exposure))] { return true }
        if day.contains(where: { $0.code >= 95 }) { return true }
        if place.kind == .mountain {
            if gust >= 40 { return true }
            if day.contains(where: { (71...77).contains($0.code) || $0.code == 85 || $0.code == 86 }) { return true }
            if place.effort == 3 && day.contains(where: { $0.feels < -5 }) { return true }
        }
        return false
    }

    static func fits(_ place: Place, _ p: Preferences, month: Int) -> Bool {
        guard let home = p.home else { return false }
        if Geo.driveMinutes(home, place.coordinate) > p.maxDrive { return false }
        if p.withKids && !place.kids { return false }
        if p.withDog && !place.dogs { return false }
        if p.freeOnly && place.paid { return false }
        if p.gentleOnly && place.effort > 1 { return false }
        return place.months.isEmpty || place.months.contains(month)
    }

    static func rank(places: [Place], forecasts: [String: [String: DayForecast]], weekend: Weekend,
                     prefs: Preferences, visits: [Visit], vetoed: Set<String> = []) -> [Suggestion] {
        guard let home = prefs.home else { return [] }
        let cal = Weekend.calendar
        var out: [Suggestion] = []
        for place in places where !vetoed.contains(place.id) {
            let drive = Geo.driveMinutes(home, place.coordinate)
            let last = visits.filter { $0.placeID == place.id }.max { $0.date < $1.date }
            for day in weekend.days where prefs.days.contains(day) {
                let date = weekend.date(of: day)
                guard fits(place, prefs, month: cal.component(.month, from: date)),
                      let f = forecasts[place.id]?[Weekend.key(for: date)],
                      !isUnsafe(place, f) else { continue }
                // Never plan a hard climb that would finish in the dark.
                if place.effort == 3 && !place.indoor && place.hours + 1.5 > f.daylightFromTen { continue }

                let w = weatherScore(place, f)
                var s = w * 0.65
                if !prefs.likes.isEmpty { s += prefs.likes.contains(place.kind) ? 14 : -8 }
                if let last {
                    let daysAgo = date.timeIntervalSince(last.date) / 86_400
                    s -= daysAgo < 60 ? 45 : daysAgo < 180 ? 22 : 4
                    if last.stars >= 4 { s += 5 }
                    if last.stars == 1 || last.stars == 2 { s -= 25 }
                }
                // A quick stop isn't worth a long drive.
                s -= Double(drive) / Double(max(prefs.maxDrive, 1)) * 6
                if place.hours * 60 < Double(drive) * 1.5 { s -= 10 }
                if !place.indoor && place.hours > f.daylightFromTen { s -= 10 }
                s += shuffle(weekend.key + place.id) * 9
                out.append(Suggestion(place: place, day: day, forecast: f, weather: w, score: s, drive: drive))
            }
        }
        return out.sorted { $0.score == $1.score ? $0.id < $1.id : $0.score > $1.score }
    }

    /// A trip to one chosen place, even if the filters would no longer suggest it.
    static func suggestion(_ place: Place, day: WeekendDay, weekend: Weekend,
                           forecasts: [String: [String: DayForecast]], home: Coordinate) -> Suggestion? {
        guard let f = forecasts[place.id]?[Weekend.key(for: weekend.date(of: day))] else { return nil }
        let w = weatherScore(place, f)
        return Suggestion(place: place, day: day, forecast: f, weather: w, score: w,
                          drive: Geo.driveMinutes(home, place.coordinate))
    }

    /// The best day for each place, so the same place isn't listed twice.
    static func onePerPlace(_ list: [Suggestion]) -> [Suggestion] {
        var seen: Set<String> = []
        return list.filter { seen.insert($0.place.id).inserted }
    }

    /// Somewhere indoors close to the trip, for when the rain arrives early.
    static func backup(for pick: Suggestion, places: [Place], prefs: Preferences, month: Int) -> Place? {
        guard !pick.place.indoor else { return nil }
        let options = places.filter {
            $0.indoor && (!prefs.withKids || $0.kids) && (!prefs.freeOnly || !$0.paid)
                && ($0.months.isEmpty || $0.months.contains(month))
        }
        func far(_ p: Place) -> Double { Geo.km(pick.place.coordinate, p.coordinate) }
        if prefs.withDog, let dog = options.filter({ $0.dogs && far($0) < 40 }).min(by: { far($0) < far($1) }) { return dog }
        return options.min { far($0) < far($1) }
    }

    /// A simple timetable. Hours after midnight.
    struct Timetable: Equatable {
        let leave: Double, arrive: Double, eat: Double, finish: Double, home: Double
        let eatsFirst: Bool
    }

    static func timetable(_ s: Suggestion, driveMinutes: Int) -> Timetable {
        let drive = Double(driveMinutes) / 60
        func quarter(_ x: Double) -> Double { (x * 4).rounded() / 4 }
        // Outdoors, start at whichever hour gives the driest visit that still ends in daylight.
        var start = 11.0
        let length = max(1, s.place.hours)
        if !s.place.indoor {
            let latest = min(14.0, s.forecast.sunset - length)
            var best = -Double.infinity
            for h in stride(from: 10.0, through: max(10.0, latest), by: 1) {
                let during = s.forecast.hours.filter { Double($0.hour) >= h && Double($0.hour) < h + length }
                guard !during.isEmpty else { continue }
                let wet = during.map { $0.rain * 20 + $0.rainChance * 0.5 }.reduce(0, +) / Double(during.count)
                let value = -wet - abs(h - 11) * 4
                if value > best { best = value; start = h }
            }
        }
        let leave = ((start - drive) * 4).rounded(.down) / 4
        let finish = quarter(start + s.place.hours)
        let eatsFirst = start >= 13
        let eat = eatsFirst ? quarter(start - 1) : max(12, finish)
        let done = eatsFirst ? finish : eat + 1
        return Timetable(leave: eatsFirst ? quarter(leave - 1) : leave, arrive: start, eat: eat,
                         finish: finish, home: quarter(done + drive), eatsFirst: eatsFirst)
    }

    /// One line on why this won.
    static func reason(_ s: Suggestion, prefs: Preferences, visits: [Visit]) -> String {
        let been = visits.contains { $0.placeID == s.place.id }
        if s.place.indoor { return been ? "Worth going back, whatever the weather does." : "Good whatever the weather does." }
        let likes = prefs.likes.contains(s.place.kind)
        if s.weather >= 75 { return likes ? "The weather's on your side, and it's your kind of place." : "One of the best forecasts within reach." }
        if s.weather >= 50 { return "Not perfect weather, but a good fit for it." }
        return "The best of a poor forecast. Bring a coat."
    }

    /// Steady 0...1 number from text, so the pick doesn't change each time you open the app.
    static func shuffle(_ text: String) -> Double {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in text.utf8 { h = (h ^ UInt64(b)) &* 0x100_0000_01b3 }
        h ^= h >> 33; h = h &* 0xff51_afd7_ed55_8ccd; h ^= h >> 33
        return Double(h % 10_000) / 10_000
    }
}
