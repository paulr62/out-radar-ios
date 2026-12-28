import Foundation
import Observation

/// The trip you've said yes to.
struct Choice: Codable, Equatable {
    let placeID: String
    let day: WeekendDay
    let weekend: String
    let date: Date
    let weatherThen: Double
}

struct SavedState: Codable {
    var prefs = Preferences()
    var visits: [Visit] = []
    var choice: Choice?
    /// Places skipped, by weekend.
    var skipped: [String: Set<String>] = [:]
}

struct SavedForecast: Codable {
    let weekend: String
    let fetched: Date
    let days: [String: [String: DayForecast]]
}

@MainActor @Observable
final class AppModel {
    enum Phase: Equatable { case loading, ready, failed(String) }

    let places: [Place]
    var prefs: Preferences { didSet { if prefs != oldValue { changed() } } }
    private(set) var visits: [Visit]
    private(set) var choice: Choice?
    private(set) var skipped: [String: Set<String>]
    private(set) var weekend: Weekend
    private(set) var forecasts: [String: [String: DayForecast]] = [:]
    private(set) var fetched: Date?
    private(set) var phase: Phase = .loading
    private(set) var ranked: [Suggestion] = []

    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private var refreshing = false

    init() {
        demo = ProcessInfo.processInfo.arguments.contains("-demo")
        places = Self.loadPlaces()
        let saved = demo ? Demo.state : (Disk.read(SavedState.self, "state") ?? SavedState())
        prefs = saved.prefs
        visits = saved.visits
        choice = saved.choice
        skipped = saved.skipped
        let now = Weekend.upcoming(from: .now)
        weekend = now
        if demo {
            forecasts = Demo.forecasts(places: places, weekend: now)
            fetched = .now
            phase = .ready
        } else if let cache = Disk.read(SavedForecast.self, "forecast"), cache.weekend == now.key {
            forecasts = cache.days
            fetched = cache.fetched
            phase = .ready
        }
        replan()
    }

    private static func loadPlaces() -> [Place] {
        guard let url = Bundle.main.url(forResource: "Places", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Place].self, from: data) else { return [] }
        return list
    }

    func place(_ id: String) -> Place? { places.first { $0.id == id } }

    // MARK: The plan

    /// What the Radar tab shows: your chosen trip, or the best suggestion.
    var current: Suggestion? {
        if let choice, choice.weekend == weekend.key, weekend.days.contains(choice.day),
           let place = place(choice.placeID), let home = prefs.home {
            return Planner.suggestion(place, day: choice.day, weekend: weekend, forecasts: forecasts, home: home)
        }
        return ranked.first
    }

    var isGoing: Bool { choice?.weekend == weekend.key && current?.place.id == choice?.placeID }

    var runnersUp: [Suggestion] {
        let id = current?.place.id
        return Array(ranked.filter { $0.place.id != id }.prefix(4))
    }

    var skippedCount: Int { skipped[weekend.key]?.count ?? 0 }

    var backup: Place? {
        guard let current else { return nil }
        let month = Weekend.calendar.component(.month, from: weekend.date(of: current.day))
        return Planner.backup(for: current, places: places, prefs: prefs, month: month)
    }

    /// Set when the forecast has gone downhill since you said yes.
    var forecastTurned: Bool {
        guard isGoing, let current, let choice, !current.place.indoor else { return false }
        return Planner.isUnsafe(current.place, current.forecast)
            || (current.weather < 45 && choice.weatherThen - current.weather > 15)
    }

    func suggestion(for place: Place, on day: WeekendDay) -> Suggestion? {
        guard let home = prefs.home else { return nil }
        return Planner.suggestion(place, day: day, weekend: weekend, forecasts: forecasts, home: home)
    }

    func choose(_ s: Suggestion) {
        choice = Choice(placeID: s.place.id, day: s.day, weekend: weekend.key,
                        date: weekend.date(of: s.day), weatherThen: s.weather)
        changed()
    }

    func cancelChoice() {
        choice = nil
        changed()
    }

    func skip(_ s: Suggestion) {
        skipped = [weekend.key: (skipped[weekend.key] ?? []).union([s.place.id])]
        changed()
    }

    func bringBackSkipped() {
        skipped = [:]
        changed()
    }

    // MARK: Places you've been

    /// A trip whose day has passed and hasn't been marked yet.
    var toConfirm: Choice? {
        guard let choice else { return nil }
        let c = Weekend.calendar
        let sameDay = c.isDate(choice.date, inSameDayAs: .now)
        let past = choice.date < c.startOfDay(for: .now)
        return past || (sameDay && c.component(.hour, from: .now) >= 16) ? choice : nil
    }

    func confirm(_ choice: Choice, went: Bool) {
        if went { visits.append(Visit(placeID: choice.placeID, date: choice.date)) }
        self.choice = nil
        changed()
    }

    func addVisit(_ place: Place, date: Date = .now) {
        visits.append(Visit(placeID: place.id, date: date))
        changed()
    }

    func update(_ visit: Visit) {
        guard let i = visits.firstIndex(where: { $0.id == visit.id }) else { return }
        visits[i] = visit
        changed()
    }

    func delete(_ visit: Visit) {
        visits.removeAll { $0.id == visit.id }
        changed()
    }

    // MARK: Weather

    func refresh(force: Bool = false) async {
        guard !demo, prefs.home != nil, !refreshing else { return }
        let now = Weekend.upcoming(from: .now)
        if now != weekend {
            let sameWeekend = now.key == weekend.key
            weekend = now
            if !sameWeekend { forecasts = [:]; fetched = nil }
            replan()
        }
        if !force, let fetched, !forecasts.isEmpty, Date.now.timeIntervalSince(fetched) < 3 * 3600 { return }
        refreshing = true
        defer { refreshing = false }
        if forecasts.isEmpty { phase = .loading }
        do {
            let new = try await WeatherLoader.load(places: places, weekend: now)
            guard !new.isEmpty else { throw ForecastError.unreadable }
            forecasts = new
            fetched = .now
            phase = .ready
            Disk.write(SavedForecast(weekend: now.key, fetched: .now, days: new), "forecast")
            changed()
        } catch is CancellationError {
            if forecasts.isEmpty { phase = .loading }
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            // An older forecast is still useful, and the screen says how old it is.
            if forecasts.isEmpty { phase = .failed(Self.explain(error)) }
        }
    }

    func backgroundRefresh() async {
        Nudge.requestBackgroundRefresh()
        await refresh(force: true)
    }

    private static func explain(_ error: Error) -> String {
        switch error {
        case let e as URLError where e.code == .notConnectedToInternet: "You're offline. Connect and try again."
        case ForecastError.busy: "The weather service is busy. Try again in a few minutes."
        default: "The forecast didn't load. Try again in a moment."
        }
    }

    // MARK: Saving

    /// Notifications can only be queued once permission has been given.
    func rescheduleNudge() { changed() }

    private func changed() {
        replan()
        guard !demo else { return }
        Disk.write(SavedState(prefs: prefs, visits: visits, choice: choice, skipped: skipped), "state")
        Nudge.schedule(on: prefs.thursdayNudge, weekend: weekend, pick: current, isGoing: isGoing)
    }

    private func replan() {
        ranked = Planner.onePerPlace(Planner.rank(
            places: places, forecasts: forecasts, weekend: weekend, prefs: prefs,
            visits: visits, vetoed: skipped[weekend.key] ?? []))
    }
}
