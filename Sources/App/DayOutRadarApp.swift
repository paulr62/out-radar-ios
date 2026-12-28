import SwiftUI

@main
struct DayOutRadarApp: App {
    static let refreshTask = "uk.teampr.dayoutradar.refresh"

    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { Nudge.requestBackgroundRefresh() }
        }
        .backgroundTask(.appRefresh(Self.refreshTask)) {
            await model.backgroundRefresh()
        }
    }
}
