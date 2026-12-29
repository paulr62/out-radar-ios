import SwiftUI

struct RootView: View {
    enum Page: Hashable { case radar, places, been }

    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var page = Self.startPage

    /// The screenshot job opens each tab with "-tab places" and so on.
    private static var startPage: Page {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("places") { return .places }
        return args.contains("been") ? .been : .radar
    }

    var body: some View {
        Group {
            if model.prefs.home == nil {
                WelcomeView()
            } else {
                TabView(selection: $page) {
                    Tab("Radar", systemImage: "dot.radiowaves.left.and.right", value: Page.radar) { RadarView() }
                    Tab("Places", systemImage: "map", value: Page.places) { PlacesView() }
                    Tab("Been", systemImage: "checkmark.circle", value: Page.been) { BeenView() }
                }
            }
        }
        .tint(Color("AccentColor"))
        .task(id: model.prefs.home) { await model.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.refresh() } }
        }
    }
}
