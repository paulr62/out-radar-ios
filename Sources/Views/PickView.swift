import SwiftUI

/// The suggested or chosen trip, and everything you need for it.
struct PickView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let pick: Suggestion

    @State private var drive: Int?
    @State private var addingEvent = false
    @State private var celebrations = 0

    private var minutes: Int { drive ?? pick.drive }
    private var plan: Planner.Timetable { Planner.timetable(pick, driveMinutes: minutes) }

    var body: some View {
        VStack(spacing: 16) {
            if model.forecastTurned { TurnedCard(backup: model.backup) }
            hero
            DayPlanCard(pick: pick, plan: plan, minutes: minutes, checked: drive != nil)
            weather
            FoodCard(place: pick.place)
            if let backup = model.backup { BackupCard(place: backup, from: pick.place) }
            if !model.isGoing {
                RunnersUp()
            }
            WithinReach(highlight: pick.place.id)
            footer
        }
        .task(id: pick.place.id) {
            drive = nil
            guard let home = model.prefs.home else { return }
            let found = await Nearby.driveMinutes(from: home, to: pick.place)
            if !Task.isCancelled { drive = found }
        }
        .sensoryFeedback(.success, trigger: celebrations)
        .sheet(isPresented: $addingEvent) {
            EventEditor(title: pick.place.name, location: "\(pick.place.name), \(pick.place.area)",
                        start: time(plan.leave), end: time(plan.home), notes: pick.place.tip)
                .ignoresSafeArea()
        }
    }

    private func time(_ hours: Double) -> Date {
        let c = Weekend.calendar
        let day = model.weekend.date(of: pick.day)
        let total = Int((hours * 60).rounded())
        return c.date(bySettingHour: total / 60, minute: total % 60, second: 0, of: day) ?? day
    }

    private var dateText: String {
        model.weekend.date(of: pick.day).formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            AerialView(place: pick.place)
                .frame(height: 260)
            VStack(alignment: .leading, spacing: 10) {
                Text(dateText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("Gorse"))
                NavigationLink(value: pick.place) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(pick.place.name)
                            .font(.title.bold())
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.headline)
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                }
                .buttonStyle(.plain)
                Text(pick.place.blurb)
                Text(Planner.reason(pick, prefs: model.prefs, visits: model.visits))
                    .foregroundStyle(.secondary)
                buttons.padding(.top, 6)
            }
            .padding()
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 24))
    }

    @ViewBuilder private var buttons: some View {
        if model.isGoing {
            MainButton(title: "Directions", symbol: "car") { Task { await Nearby.openDirections(to: pick.place) } }
            ViewThatFits(in: .horizontal) {
                HStack { goingExtras }
                VStack(alignment: .leading) { goingExtras }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        } else {
            MainButton(title: "We're Going", symbol: "checkmark") {
                celebrations += 1
                withAnimation(reduceMotion ? nil : .smooth) { model.choose(pick) }
            }
            Button {
                withAnimation(reduceMotion ? nil : .smooth) { model.skip(pick) }
            } label: {
                Text("Not This One").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
    }

    @ViewBuilder private var goingExtras: some View {
        Button("Calendar", systemImage: "calendar.badge.plus") { addingEvent = true }
        ShareLink(item: shareText) { Label("Share", systemImage: "square.and.arrow.up") }
        Button("Change", systemImage: "arrow.uturn.backward") {
            withAnimation(reduceMotion ? nil : .smooth) { model.cancelChoice() }
        }
    }

    private var shareText: String {
        "Day out on \(dateText): \(pick.place.name), \(pick.place.area). \(WeatherWords.summary(pick.forecast)). Leaving about \(WeatherWords.clock(plan.leave))."
    }

    private var weather: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Weather").font(.headline)
                Text(WeatherWords.summary(pick.forecast)).foregroundStyle(.secondary)
            }
            HourStrip(forecast: pick.forecast)
            Text("Sunset is at \(WeatherWords.clock(pick.forecast.sunset)). The percentages are the chance of rain.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    private var footer: some View {
        VStack(spacing: 6) {
            if let fetched = model.fetched {
                Text("Forecast checked \(fetched.formatted(.relative(presentation: .named)))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            WeatherCredit()
        }
        .padding(.top, 8)
    }
}

struct TurnedCard: View {
    let backup: Place?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("The forecast has got worse", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(Color("Gorse"))
            Text("Check for Met Office warnings before you set off.")
                .foregroundStyle(.secondary)
            if let backup {
                NavigationLink("Look at \(backup.name) instead", value: backup)
            }
        }
        .card()
    }
}

struct DayPlanCard: View {
    let pick: Suggestion
    let plan: Planner.Timetable
    let minutes: Int
    let checked: Bool

    private struct Step: Identifiable {
        let time: Double
        let title: String
        let symbol: String
        var id: String { title }
    }

    private var steps: [Step] {
        let leave = Step(time: plan.leave, title: "Leave home", symbol: "house")
        let arrive = Step(time: plan.arrive, title: "Get to \(pick.place.name)", symbol: pick.place.kind.symbol)
        let eat = Step(time: plan.eat, title: plan.eatsFirst ? "Eat first" : "Stop for food", symbol: "fork.knife")
        let home = Step(time: plan.home, title: "Back home", symbol: "moon")
        return plan.eatsFirst ? [leave, eat, arrive, home] : [leave, arrive, eat, home]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("The Plan").font(.headline)
                Text("\(checked ? "" : "Roughly ")\(minutes) minutes each way. \(pick.place.hoursText) there.")
                    .foregroundStyle(.secondary)
            }
            ForEach(steps) { step in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(WeatherWords.clock(step.time))
                        .font(.body.monospacedDigit().weight(.semibold))
                    Label(step.title, systemImage: step.symbol)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .card()
    }
}

struct FoodCard: View {
    let place: Place
    @State private var spots: [FoodSpot] = []
    @State private var state = Phase.loading

    private enum Phase { case loading, done, failed }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Eat Nearby").font(.headline)
            switch state {
            case .loading:
                ProgressView().frame(maxWidth: .infinity)
            case .failed:
                Text("Couldn't reach Apple Maps.").foregroundStyle(.secondary)
                Button("Try Again") { Task { await load() } }
            case .done where spots.isEmpty:
                Text("Nothing listed nearby, so pack a lunch.").foregroundStyle(.secondary)
            case .done:
                ForEach(spots) { spot in
                    Button { spot.item.openInMaps() } label: {
                        HStack {
                            Label(spot.name, systemImage: spot.symbol)
                                .foregroundStyle(Color.primary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 12)
                            Text(Measurement(value: spot.km, unit: UnitLength.kilometers),
                                 format: .measurement(width: .abbreviated, usage: .road))
                                .foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens in Maps")
                }
                Text("Tap one for opening hours.").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .card()
        .task(id: place.id) { await load() }
    }

    private func load() async {
        state = .loading
        do {
            let found = try await Nearby.food(near: place.coordinate)
            guard !Task.isCancelled else { return }
            spots = found
            state = .done
        } catch {
            if !Task.isCancelled { state = .failed }
        }
    }
}

struct BackupCard: View {
    @Environment(AppModel.self) private var model
    let place: Place
    let from: Place

    var body: some View {
        NavigationLink(value: place) {
            VStack(alignment: .leading, spacing: 6) {
                Label("If it rains", systemImage: "umbrella")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tint)
                Text(place.name).font(.headline)
                Text("\(place.blurb) About \(Geo.driveMinutes(from.coordinate, place.coordinate)) minutes from \(from.name).")
                    .foregroundStyle(.secondary)
                if model.prefs.withDog && !place.dogs {
                    Text("Probably not one for the dog.").foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .card()
        }
        .buttonStyle(.plain)
    }
}

struct RunnersUp: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if !model.runnersUp.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Also Good").font(.headline).padding(.bottom, 6)
                ForEach(model.runnersUp) { s in
                    NavigationLink(value: s.place) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.place.name).foregroundStyle(Color.primary)
                                Text("\(s.day.title). \(WeatherWords.summary(s.forecast))")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 52)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                if model.skippedCount > 0 {
                    Button("Bring Back Skipped Places") { withAnimation { model.bringBackSkipped() } }
                        .padding(.top, 8)
                }
            }
            .card()
        }
    }
}

struct WithinReach: View {
    @Environment(AppModel.self) private var model
    let highlight: String

    var body: some View {
        if let home = model.prefs.home, model.ranked.count > 2 {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Within Reach").font(.headline)
                    Text("^[\(model.ranked.count) place](inflect: true) around you, by direction and distance. Bigger dots have better weather.")
                        .foregroundStyle(.secondary)
                }
                RadarDial(dots: RadarDial.dots(home: home, suggestions: model.ranked), highlight: highlight)
                    .frame(maxWidth: 340)
                    .frame(maxWidth: .infinity)
            }
            .card()
        }
    }
}
