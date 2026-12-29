import SwiftUI

struct RadarView: View {
    @Environment(AppModel.self) private var model
    @State private var showSettings = Demo.showing("settings")
    @State private var path: [Place] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 16) {
                    if let trip = model.toConfirm { ConfirmCard(choice: trip) }
                    content
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(Demo.showing("bottom") ? .bottom : .top)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(model.isGoing ? "You're Going" : "This Weekend")
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0) }
            .refreshable { await model.refresh(force: true) }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    WhoMenu()
                    Button("Settings", systemImage: "gearshape") { showSettings = true }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .onAppear {
                guard let pick = model.current else { return }
                if Demo.showing("going"), !model.isGoing { model.choose(pick) }
                if Demo.showing("place") { path = [pick.place] }
            }
        }
    }

    @ViewBuilder private var content: some View {
        if let pick = model.current {
            PickView(pick: pick)
        } else {
            switch model.phase {
            case .loading:
                VStack(spacing: 20) {
                    RadarDial(dots: [], sweeping: true).frame(maxWidth: 260)
                    Text("Checking the weekend weather").foregroundStyle(.secondary)
                }
                .padding(.top, 48)
            case .failed(let why):
                ContentUnavailableView {
                    Label("No Forecast", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(why)
                } actions: {
                    Button("Try Again") { Task { await model.refresh(force: true) } }.buttonStyle(.bordered)
                }
                .padding(.top, 48)
            case .ready:
                NothingFits(openSettings: { showSettings = true })
            }
        }
    }
}

/// Quick changes that vary from week to week.
struct WhoMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Menu("This weekend's options", systemImage: "line.3.horizontal.decrease") {
            Section("Coming along") {
                Toggle("Kids", systemImage: "figure.and.child.holdinghands", isOn: $model.prefs.withKids)
                Toggle("Dog", systemImage: "dog", isOn: $model.prefs.withDog)
            }
            Section("Keep it") {
                Toggle("Free to get in", systemImage: "sterlingsign.circle", isOn: $model.prefs.freeOnly)
                Toggle("Easy going", systemImage: "figure.walk", isOn: $model.prefs.gentleOnly)
            }
            Section("Free on") {
                Toggle("Saturday", isOn: $model.prefs.saturday)
                Toggle("Sunday", isOn: $model.prefs.sunday)
            }
        }
        .menuActionDismissBehavior(.disabled)
    }
}

struct NothingFits: View {
    @Environment(AppModel.self) private var model
    let openSettings: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Nothing Fits", systemImage: "binoculars")
        } description: {
            Text(model.skippedCount > 0
                 ? "You've skipped everything that matched."
                 : "No place matches your drive time and options for this weekend.")
        } actions: {
            if model.skippedCount > 0 {
                Button("Bring Back Skipped Places") { withAnimation { model.bringBackSkipped() } }.buttonStyle(.bordered)
            }
            Button("Change Options", action: openSettings).buttonStyle(.bordered)
        }
        .padding(.top, 48)
    }
}

struct ConfirmCard: View {
    @Environment(AppModel.self) private var model
    let choice: Choice

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Did you get to \(model.place(choice.placeID)?.name ?? "your day out")?")
                .font(.headline)
            HStack {
                Button("We Went", systemImage: "checkmark") { withAnimation { model.confirm(choice, went: true) } }
                Button("Not This Time") { withAnimation { model.confirm(choice, went: false) } }
            }
            .buttonStyle(.bordered)
        }
        .card()
    }
}
