import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var findingHome = false
    @State private var blocked = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section {
                    Button { findingHome = true } label: {
                        LabeledContent("Starting point", value: model.prefs.homeName).foregroundStyle(Color.primary)
                    }
                    Picker("Longest drive", selection: $model.prefs.maxDrive) {
                        ForEach([30, 45, 60, 75, 90, 120, 150], id: \.self) { Text("\($0) minutes").tag($0) }
                    }
                }
                Section {
                    Toggle("Thursday nudge", isOn: $model.prefs.thursdayNudge)
                    if blocked {
                        Button("Allow notifications in Settings") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                        }
                    }
                } footer: {
                    Text("The weekend's pick, on Thursdays at 6pm.")
                }
                Section {
                    ForEach(PlaceKind.allCases) { kind in LikeRow(kind: kind) }
                } header: {
                    Text("What You Like")
                } footer: {
                    Text("These get a head start. Leave them all off to be surprised.")
                }
                Section {
                    Toggle("Bringing kids", isOn: $model.prefs.withKids)
                    Toggle("Bringing the dog", isOn: $model.prefs.withDog)
                    Toggle("Free to get in", isOn: $model.prefs.freeOnly)
                    Toggle("Easy going", isOn: $model.prefs.gentleOnly)
                    Toggle("Free on Saturday", isOn: $model.prefs.saturday)
                    Toggle("Free on Sunday", isOn: $model.prefs.sunday)
                } header: {
                    Text("Options")
                } footer: {
                    Text("You can also change these from the menu on the Radar tab.")
                }
                Section { WeatherCredit() } footer: {
                    Text("Always check opening times and Met Office warnings before you travel.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(isPresented: $findingHome) { HomePicker() }
            .onChange(of: model.prefs.thursdayNudge) { _, on in
                if on { Task { await turnOnNudge() } }
            }
        }
    }

    private func turnOnNudge() async {
        if await Nudge.askPermission() {
            blocked = false
            model.rescheduleNudge()
        } else {
            model.prefs.thursdayNudge = false
            blocked = await Nudge.isBlocked()
        }
    }
}

private struct LikeRow: View {
    @Environment(AppModel.self) private var model
    let kind: PlaceKind

    private var on: Bool { model.prefs.likes.contains(kind) }

    var body: some View {
        Button {
            if on { model.prefs.likes.remove(kind) } else { model.prefs.likes.insert(kind) }
        } label: {
            HStack {
                Label(kind.title, systemImage: kind.symbol).foregroundStyle(Color.primary)
                Spacer()
                if on { Image(systemName: "checkmark").foregroundStyle(.tint) }
            }
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
