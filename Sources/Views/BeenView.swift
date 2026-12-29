import SwiftUI

struct BeenView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: Visit?

    private var visits: [Visit] { model.visits.sorted { $0.date > $1.date } }
    private var different: Int { Set(model.visits.map(\.placeID)).count }

    var body: some View {
        NavigationStack {
            List {
                if !visits.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(different) of \(model.places.count) places").font(.headline)
                            ProgressView(value: Double(different), total: Double(max(model.places.count, 1)))
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 4)
                    }
                    Section {
                        ForEach(visits) { visit in
                            Button { editing = visit } label: { VisitRow(visit: visit) }
                                .swipeActions {
                                    Button("Delete", systemImage: "trash", role: .destructive) { model.delete(visit) }
                                }
                        }
                    } footer: {
                        Text("Places you've been to lately drop down the list, and ones you rated highly come back round.")
                    }
                }
            }
            .overlay {
                if visits.isEmpty {
                    ContentUnavailableView("No Days Out Yet", systemImage: "figure.hiking",
                                           description: Text("When you've been on a trip it shows up here, ready to rate."))
                }
            }
            .navigationTitle("Been")
            .sheet(item: $editing) { VisitEditor(visit: $0) }
        }
    }
}

private struct VisitRow: View {
    @Environment(AppModel.self) private var model
    let visit: Visit

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.place(visit.placeID)?.name ?? "A place no longer listed")
                .foregroundStyle(Color.primary)
            Text(visit.date.formatted(date: .long, time: .omitted))
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
            if visit.stars > 0 {
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { n in
                        Image(systemName: n <= visit.stars ? "star.fill" : "star")
                    }
                }
                .font(.footnote)
                .foregroundStyle(Color("GorseFill"))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("^[\(visit.stars) star](inflect: true)")
            } else {
                Text("Tap to rate").font(.footnote).foregroundStyle(.tint)
            }
            if !visit.note.isEmpty {
                Text(visit.note).font(.subheadline).foregroundStyle(Color.secondary)
            }
        }
    }
}

private struct VisitEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var visit: Visit
    @State private var date: Date

    init(visit: Visit) {
        _visit = State(initialValue: visit)
        _date = State(initialValue: visit.date)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("How Was It?") { StarPicker(stars: $visit.stars) }
                Section("Notes") {
                    TextField("Worth remembering for next time", text: $visit.note, axis: .vertical).lineLimit(3...8)
                }
                Section { DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date) }
            }
            .navigationTitle(model.place(visit.placeID)?.name ?? "Day Out")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        model.update(Visit(id: visit.id, placeID: visit.placeID, date: date, stars: visit.stars, note: visit.note))
        dismiss()
    }
}
