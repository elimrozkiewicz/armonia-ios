import SwiftUI

struct WorkoutSession: Identifiable, Codable {
    let id: UUID
    var title: String
    var minutes: Int
    var isPreset: Bool
    var done: Bool

    init(
        id: UUID = UUID(),
        title: String,
        minutes: Int,
        isPreset: Bool = false,
        done: Bool = false
    ) {
        self.id = id
        self.title = title
        self.minutes = minutes
        self.isPreset = isPreset
        self.done = done
    }
}

final class MovementStore: ObservableObject {
    @AppStorage("movementSessionsJSON") private var sessionsJSON: String = ""
    @Published var sessions: [WorkoutSession] = []

    init() {
        load()
    }

    func addCustom(title: String, minutes: Int) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        sessions.insert(
            WorkoutSession(title: trimmed, minutes: max(1, minutes), isPreset: false, done: false),
            at: 0
        )
        save()
    }

    func toggleDone(id: UUID) {
        guard let idx = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[idx].done.toggle()
        save()
    }

    func remove(at offsets: IndexSet) {
        sessions.remove(atOffsets: offsets)
        save()
    }

    var totalCompletedMinutes: Int {
        sessions.filter(\.done).reduce(0) { $0 + $1.minutes }
    }

    private func load() {
        guard !sessionsJSON.isEmpty,
              let data = sessionsJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([WorkoutSession].self, from: data) else {
            sessions = [
                WorkoutSession(title: "Mobilność poranna", minutes: 10, isPreset: true, done: false),
                WorkoutSession(title: "Spacer w tempie umiarkowanym", minutes: 30, isPreset: true, done: false),
                WorkoutSession(title: "Rozciąganie po dniu", minutes: 15, isPreset: true, done: false)
            ]
            return
        }
        sessions = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(sessions) {
            sessionsJSON = String(decoding: data, as: UTF8.self)
        }
    }
}

struct MovementView: View {
    let language: AppLanguage
    @StateObject private var store = MovementStore()

    @State private var customTitle = ""
    @State private var customMinutes = "20"

    var body: some View {
        ZStack {
            ArmoniaPalette.sageBg.ignoresSafeArea()

            List {
                Section(language == .pl ? "Podsumowanie" : "Summary") {
                    HStack {
                        Text(language == .pl ? "Ukończony czas ruchu" : "Completed movement time")
                        Spacer()
                        Text("\(store.totalCompletedMinutes) min")
                            .font(.headline)
                            .foregroundStyle(ArmoniaPalette.forestDark)
                    }
                }

                Section(language == .pl ? "Dodaj własny trening" : "Add custom workout") {
                    TextField(
                        language == .pl ? "Nazwa (np. Joga, Basen)" : "Title (e.g. Yoga, Swim)",
                        text: $customTitle
                    )
                    TextField(
                        language == .pl ? "Czas (min)" : "Minutes",
                        text: $customMinutes
                    )
                    .keyboardType(.numberPad)

                    Button(language == .pl ? "Dodaj do planu" : "Add to plan") {
                        let mins = Int(customMinutes) ?? 15
                        store.addCustom(title: customTitle, minutes: mins)
                        customTitle = ""
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ArmoniaPalette.forestDark)
                }

                Section(language == .pl ? "Treningi i planer (offline)" : "Workouts & planner (offline)") {
                    if store.sessions.isEmpty {
                        Text(language == .pl ? "Brak treningów." : "No workouts yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.sessions) { session in
                            Button {
                                store.toggleDone(id: session.id)
                            } label: {
                                HStack {
                                    Image(systemName: session.done ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(session.done ? ArmoniaPalette.forestDark : ArmoniaPalette.gold)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(session.title)
                                            .strikethrough(session.done)
                                            .foregroundStyle(ArmoniaPalette.ink)
                                        Text(
                                            session.isPreset
                                                ? (language == .pl ? "Gotowy" : "Preset")
                                                : (language == .pl ? "Własny" : "Custom")
                                        )
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("\(session.minutes) min")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(ArmoniaPalette.forestDark)
                                }
                            }
                        }
                        .onDelete(perform: store.remove)
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(language == .pl ? "Ruch" : "Movement")
    }
}
