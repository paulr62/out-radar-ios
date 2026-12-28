import SwiftUI

struct PlaceDetailView: View {
    @Environment(AppModel.self) private var model
    let place: Place
    @State private var logged = 0

    private var options: [Suggestion] {
        model.weekend.days.compactMap { model.suggestion(for: place, on: $0) }
    }

    private var timesBeen: Int { model.visits.filter { $0.placeID == place.id }.count }

    private var website: URL {
        var c = URLComponents(string: "https://www.google.com/search")!
        c.queryItems = [.init(name: "q", value: "\(place.name) \(place.area) opening times")]
        return c.url!
    }

    var body: some View {
        List {
            Section {
                AerialView(place: place)
                    .frame(height: 240)
                    .listRowInsets(EdgeInsets())
                VStack(alignment: .leading, spacing: 8) {
                    Text(place.blurb)
                    Text(place.tip).foregroundStyle(.secondary)
                }
            }
            Section("This Weekend") {
                if options.isEmpty {
                    Text("No forecast yet").foregroundStyle(.secondary)
                }
                ForEach(options) { option in DayRow(option: option) }
            }
            Section("Good to Know") {
                Label(place.hoursText, systemImage: "clock")
                Label(place.effortText, systemImage: "figure.walk")
                Label(place.paid ? "Entry or parking charge" : "Usually free to get in", systemImage: "sterlingsign.circle")
                Label(place.dogs ? "Dogs usually welcome on a lead" : "Leave the dog at home", systemImage: "dog")
                if !place.kids { Label("Better without small kids", systemImage: "figure.and.child.holdinghands") }
                Link(destination: website) { Label("Check opening times", systemImage: "safari") }
                Button("Directions", systemImage: "car") { Task { await Nearby.openDirections(to: place) } }
            }
            Section {
                Button("I've Been Here", systemImage: "checkmark.circle") {
                    model.addVisit(place)
                    logged += 1
                }
            } footer: {
                if timesBeen > 0 { Text("Logged ^[\(timesBeen) time](inflect: true). See the Been tab.") }
            }
        }
        .navigationTitle(place.name)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: logged)
    }
}

private struct DayRow: View {
    @Environment(AppModel.self) private var model
    let option: Suggestion

    private var chosen: Bool {
        model.isGoing && model.current?.id == option.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(option.day.title).font(.headline)
                Text(WeatherWords.summary(option.forecast)).foregroundStyle(.secondary)
            }
            HourStrip(forecast: option.forecast)
            if chosen {
                Label("You're going", systemImage: "checkmark.circle.fill").foregroundStyle(.tint)
            } else if Planner.isUnsafe(option.place, option.forecast) {
                Label("Not a safe day for this one", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Color("Gorse"))
            } else {
                Button("Go on \(option.day.title)") { model.choose(option) }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
            }
        }
        .padding(.vertical, 4)
    }
}
