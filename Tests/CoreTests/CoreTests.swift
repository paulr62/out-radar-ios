import XCTest
@testable import RadarCore

final class CoreTests: XCTestCase {
    static let places: [Place] = {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try! JSONDecoder().decode([Place].self, from: Data(contentsOf: root.appendingPathComponent("Sources/Resources/Places.json")))
    }()
    var places: [Place] { Self.places }
    let belfast = Coordinate(lat: 54.597, lon: -5.930)

    func at(_ s: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Europe/London"); f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.date(from: s)!
    }
    func day(_ key: String, chance: Double = 5, rain: Double = 0, gust: Double = 12, temp: Double = 12, code: Int = 1, sunset: Double = 20, wetFrom: Int = 0) -> DayForecast {
        DayForecast(key: key, hours: (0..<24).map {
            let on = $0 >= wetFrom
            return HourWeather(hour: $0, temp: temp, feels: temp, rainChance: on ? chance : 5, rain: on ? rain : 0, code: on ? code : 1, gust: gust)
        }, sunset: sunset)
    }
    func all(_ sat: DayForecast, _ sun: DayForecast) -> [String: [String: DayForecast]] {
        Dictionary(uniqueKeysWithValues: places.map { ($0.id, [sat.key: sat, sun.key: sun]) })
    }
    var prefs: Preferences { var p = Preferences(); p.home = belfast; return p }
    var june: Weekend { Weekend.upcoming(from: at("2027-06-02 09:00")) }

    func testWeekendRollsOver() {
        XCTAssertEqual(Weekend.upcoming(from: at("2026-12-28 17:26")).key, "2027-01-02")
        XCTAssertEqual(Weekend.upcoming(from: at("2027-01-01 23:59")).key, "2027-01-02")
        XCTAssertEqual(Weekend.upcoming(from: at("2027-01-02 09:00")).days, [.saturday, .sunday])
        XCTAssertEqual(Weekend.upcoming(from: at("2027-01-02 15:00")).days, [.sunday])
        let sunday = Weekend.upcoming(from: at("2027-01-03 09:00"))
        XCTAssertEqual(sunday.key, "2027-01-02"); XCTAssertEqual(sunday.days, [.sunday])
        XCTAssertEqual(Weekend.upcoming(from: at("2027-01-03 13:00")).key, "2027-01-09")
        // Clocks go forward on 28 March 2027.
        let spring = Weekend.upcoming(from: at("2027-03-25 09:00"))
        XCTAssertEqual(Weekend.key(for: spring.date(of: .sunday)), "2027-03-28")
        XCTAssertEqual(Weekend.nextThursday(after: at("2026-12-28 17:26")), at("2026-12-31 18:00"))
        XCTAssertEqual(Weekend.nextThursday(after: at("2026-12-31 18:30")), at("2027-01-07 18:00"))
    }

    func testPlacesAreSane() {
        XCTAssertGreaterThan(places.count, 60)
        for p in places {
            XCTAssert((54.0...55.4).contains(p.lat) && (-8.2 ... -5.4).contains(p.lon), p.id)
            XCTAssert((0...2).contains(p.exposure) && (1...3).contains(p.effort), p.id)
        }
    }

    func testSunnyGoesOutAndWetGoesIn() {
        let sunny = Planner.rank(places: places, forecasts: all(day("2027-06-05"), day("2027-06-06")), weekend: june, prefs: prefs, visits: [])
        XCTAssertFalse(sunny[0].place.indoor)
        let w = day("2027-06-05", chance: 95, rain: 2, gust: 35, code: 63), w2 = day("2027-06-06", chance: 95, rain: 2, gust: 35, code: 63)
        XCTAssertTrue(Planner.rank(places: places, forecasts: all(w, w2), weekend: june, prefs: prefs, visits: [])[0].place.indoor)
    }

    func testPicksTheBetterDay() {
        let r = Planner.rank(places: places, forecasts: all(day("2027-06-05", chance: 90, rain: 1.5, code: 61), day("2027-06-06")), weekend: june, prefs: prefs, visits: [])
        XCTAssertEqual(r[0].day, .sunday)
        var p = prefs; p.days = [.saturday]
        XCTAssert(Planner.rank(places: places, forecasts: all(day("2027-06-05"), day("2027-06-06")), weekend: june, prefs: p, visits: []).allSatisfy { $0.day == .saturday })
    }

    func testFiltersAndVeto() {
        var p = prefs; p.withDog = true; p.withKids = true; p.freeOnly = true; p.gentleOnly = true; p.maxDrive = 60
        let f = all(day("2027-06-05"), day("2027-06-06"))
        let r = Planner.rank(places: places, forecasts: f, weekend: june, prefs: p, visits: [])
        XCTAssertFalse(r.isEmpty)
        XCTAssert(r.allSatisfy { $0.place.dogs && $0.place.kids && !$0.place.paid && $0.place.effort == 1 && $0.drive <= 60 })
        let next = Planner.rank(places: places, forecasts: f, weekend: june, prefs: p, visits: [], vetoed: [r[0].place.id])
        XCTAssertNotEqual(next[0].place.id, r[0].place.id)
        XCTAssertEqual(r.map(\.id), Planner.rank(places: places, forecasts: f, weekend: june, prefs: p, visits: []).map(\.id))
    }

    func testRecentVisitsDrop() {
        let f = all(day("2027-06-05"), day("2027-06-06"))
        let top = Planner.rank(places: places, forecasts: f, weekend: june, prefs: prefs, visits: [])[0]
        let after = Planner.rank(places: places, forecasts: f, weekend: june, prefs: prefs, visits: [Visit(placeID: top.place.id, date: at("2027-05-30 12:00"))])
        XCTAssertNotEqual(after[0].place.id, top.place.id)
    }

    func testSafety() {
        let donard = places.first { $0.id == "slieve-donard" }!
        XCTAssertTrue(Planner.isUnsafe(donard, day("x", gust: 42)))
        XCTAssertTrue(Planner.isUnsafe(donard, day("x", code: 73)))
        XCTAssertFalse(Planner.isUnsafe(donard, day("x")))
        XCTAssertTrue(Planner.isUnsafe(places.first { $0.id == "giants-causeway" }!, day("x", gust: 47)))
        XCTAssertFalse(Planner.isUnsafe(places.first { $0.id == "ulster-museum" }!, day("x", gust: 80)))
        let jan = Weekend.upcoming(from: at("2026-12-28 17:26"))
        let r = Planner.rank(places: places, forecasts: all(day("2027-01-02", sunset: 16.2), day("2027-01-03", sunset: 16.2)), weekend: jan, prefs: prefs, visits: [])
        XCTAssertFalse(r.contains { $0.place.id == "slieve-donard" })
        XCTAssertFalse(r.contains { $0.place.id == "marble-arch-caves" })
    }

    func testTimetableStaysInOrderAndInDaylight() {
        for sunset in [16.1, 18.0, 21.9] {
            let r = Planner.rank(places: places, forecasts: all(day("2027-06-05", chance: 80, rain: 1, code: 61, sunset: sunset, wetFrom: 13), day("2027-06-06", sunset: sunset)), weekend: june, prefs: prefs, visits: [])
            for s in r {
                let t = Planner.timetable(s, driveMinutes: s.drive)
                XCTAssertLessThan(t.leave, t.arrive); XCTAssertLessThan(t.arrive, t.finish + 0.01); XCTAssertGreaterThan(t.home, t.finish)
                if t.eatsFirst { XCTAssertLessThan(t.leave, t.eat) } else { XCTAssertGreaterThanOrEqual(t.eat, t.finish) }
                if !s.place.indoor && s.place.hours <= s.forecast.daylightFromTen { XCTAssertLessThanOrEqual(t.finish, sunset + 0.26, s.id) }
            }
        }
    }

    func testBackupIsNearAndIndoors() {
        let r = Planner.rank(places: places, forecasts: all(day("2027-06-05"), day("2027-06-06")), weekend: june, prefs: prefs, visits: [])
        let newcastle = r.first { $0.place.id == "tollymore" }!
        XCTAssertEqual(Planner.backup(for: newcastle, places: places, prefs: prefs, month: 6)?.id, "down-museum")
    }

    func testWords() {
        XCTAssertEqual(WeatherWords.summary(day("x", chance: 80, rain: 1, code: 61, wetFrom: 14)), "Dry until 2pm, 12°, light wind")
        XCTAssertEqual(WeatherWords.summary(day("x")), "Dry with some sun, 12°, light wind")
        XCTAssertEqual(WeatherWords.summary(day("x", chance: 90, rain: 1, gust: 50, code: 61)), "Wet all day, 12°, very windy")
        XCTAssertEqual(WeatherWords.clock(9.75), "9:45")
    }

    func testParsesOneAndMany() throws {
        let one = """
        {"hourly":{"time":["2027-01-02T10:00","2027-01-02T11:00"],"temperature_2m":[5.1,null],"apparent_temperature":[2,3],"precipitation_probability":[null,20],"precipitation":[0,0],"weather_code":[3,3],"wind_gusts_10m":[15,16]},"daily":{"time":["2027-01-02"],"sunset":["2027-01-02T16:15"]}}
        """
        let r = try OpenMeteo.parse(Data(one.utf8), count: 1)
        XCTAssertEqual(r[0]["2027-01-02"]?.sunset, 16.25)
        XCTAssertEqual(r[0]["2027-01-02"]?.hours.count, 1)
        XCTAssertEqual(try OpenMeteo.parse(Data("[\(one),\(one)]".utf8), count: 2).count, 2)
        XCTAssertThrowsError(try OpenMeteo.parse(Data(#"{"error":true}"#.utf8), count: 1))
        XCTAssertThrowsError(try OpenMeteo.parse(Data(one.utf8), count: 2))
    }
}
