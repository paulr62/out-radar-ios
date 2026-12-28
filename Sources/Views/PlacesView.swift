import SwiftUI

struct PlacesView: View {
    @Environment(AppModel.self) private var model
    @State private var text = ""
    @State private var kind: PlaceKind?

    private struct Row: Identifiable {
        let place: Place
        let minutes: Int
        var id: String { place.id }
    }

    private var rows: [Row] {
        guard let home = model.prefs.home else { return [] }
        return model.places
            .filter { kind == nil || $0.kind == kind }
            .filter { text.isEmpty || $0.name.localizedStandardContains(text) || $0.area.localizedStandardContains(text) }
            .map { Row(place: $0, minutes: Geo.driveMinutes(home, $0.coordinate)) }
            .sorted { $0.minutes < $1.minutes }
    }

    var body: some View {
        NavigationStack {
            List(rows) { row in
                NavigationLink(value: row.place) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.place.name)
                            Text("\(row.place.area), about \(row.minutes) min")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: row.place.kind.symbol).foregroundStyle(.tint)
                    }
                }
            }
            .overlay {
                if rows.isEmpty { ContentUnavailableView.search(text: text) }
            }
            .navigationTitle("Places")
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0) }
            .searchable(text: $text, prompt: "Name or town")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Type of place", systemImage: "line.3.horizontal.decrease") {
                        Picker("Type of place", selection: $kind) {
                            Text("Everything").tag(PlaceKind?.none)
                            ForEach(PlaceKind.allCases) { k in
                                Label(k.title, systemImage: k.symbol).tag(PlaceKind?.some(k))
                            }
                        }
                    }
                }
            }
        }
    }
}
