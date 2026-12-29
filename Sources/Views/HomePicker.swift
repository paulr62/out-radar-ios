import SwiftUI

struct HomePicker: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var text = ""
    @State private var results: [FoundHome] = []
    @State private var searched = ""
    @State private var locating = false
    @State private var problem: String?
    @State private var denied = false
    @State private var locator = LocationOnce()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(action: useLocation) {
                        HStack {
                            Label("Use my current location", systemImage: "location")
                            Spacer()
                            if locating { ProgressView() }
                        }
                    }
                    .disabled(locating)
                    if denied {
                        Button("Turn on location in Settings", systemImage: "gear") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }
                } footer: {
                    Text(problem ?? "Saved on this phone. The coordinates go to Apple Maps for drive times, and nowhere else.")
                }
                if !results.isEmpty {
                    Section("Results") {
                        ForEach(results) { home in
                            Button { save(home.coordinate, home.name) } label: {
                                VStack(alignment: .leading) {
                                    Text(home.name).foregroundStyle(Color.primary)
                                    Text(home.detail).font(.subheadline).foregroundStyle(Color.secondary)
                                }
                            }
                        }
                    }
                } else if !searched.isEmpty && searched == text {
                    ContentUnavailableView.search(text: searched)
                }
            }
            .navigationTitle("Starting Point")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Town, street or postcode")
            .autocorrectionDisabled()
            .task(id: text) { await search() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func search() async {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard query.count >= 3 else { results = []; searched = ""; return }
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        let found = (try? await Nearby.homes(matching: query)) ?? []
        guard !Task.isCancelled else { return }
        results = found
        searched = text
    }

    private func useLocation() {
        locating = true
        problem = nil
        Task {
            defer { locating = false }
            do {
                save(try await locator.locate(), "Your location")
            } catch LocationOnce.Failure.denied {
                denied = true
                problem = "Location is off for this app. Search for your town instead, or turn it on in Settings."
            } catch {
                problem = "Couldn't find where you are. Search for your town instead."
            }
        }
    }

    private func save(_ c: Coordinate, _ name: String) {
        var prefs = model.prefs
        prefs.home = c
        prefs.homeName = name
        model.prefs = prefs
        dismiss()
    }
}
