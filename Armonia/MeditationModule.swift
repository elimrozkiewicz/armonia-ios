import SwiftUI

enum BreathPattern: String, CaseIterable {
    case box4444
    case relax478

    func title(language: AppLanguage) -> String {
        switch (self, language) {
        case (.box4444, .pl): return "Oddech pudełkowy (4–4–4–4)"
        case (.box4444, .en): return "Box breathing (4–4–4–4)"
        case (.relax478, .pl): return "Spokojny wieczór (4–7–8)"
        case (.relax478, .en): return "Calm evening (4–7–8)"
        }
    }

    var phases: [(namePL: String, nameEN: String, seconds: Int)] {
        switch self {
        case .box4444:
            return [
                ("Wdech", "Inhale", 4),
                ("Zatrzymaj", "Hold", 4),
                ("Wydech", "Exhale", 4),
                ("Pauza", "Hold", 4)
            ]
        case .relax478:
            return [
                ("Wdech", "Inhale", 4),
                ("Zatrzymaj", "Hold", 7),
                ("Wydech", "Exhale", 8)
            ]
        }
    }
}

struct GratitudeEntry: Identifiable, Codable {
    let id: UUID
    var text: String
    var date: Date

    init(id: UUID = UUID(), text: String, date: Date = Date()) {
        self.id = id
        self.text = text
        self.date = date
    }
}

final class GratitudeStore: ObservableObject {
    @AppStorage("gratitudeEntriesJSON") private var entriesJSON: String = ""
    @Published var entries: [GratitudeEntry] = []

    init() {
        load()
    }

    func add(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        entries.insert(GratitudeEntry(text: trimmed), at: 0)
        save()
    }

    func remove(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        save()
    }

    private func load() {
        guard !entriesJSON.isEmpty,
              let data = entriesJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([GratitudeEntry].self, from: data) else {
            entries = [
                GratitudeEntry(text: "Spokojny poranek i filiżanka herbaty.")
            ]
            return
        }
        entries = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            entriesJSON = String(decoding: data, as: UTF8.self)
        }
    }
}

struct MeditationView: View {
    let language: AppLanguage
    @StateObject private var store = GratitudeStore()

    @State private var pattern: BreathPattern = .box4444
    @State private var isRunning = false
    @State private var phaseIndex = 0
    @State private var secondsLeft = 4
    @State private var cyclesCompleted = 0
    @State private var gratitudeText = ""

    private var currentPhase: (namePL: String, nameEN: String, seconds: Int) {
        let phases = pattern.phases
        return phases[phaseIndex % phases.count]
    }

    var body: some View {
        ZStack {
            ArmoniaPalette.sageBg.ignoresSafeArea()

            List {
                Section(language == .pl ? "Timer oddechu" : "Breathing timer") {
                    Picker(language == .pl ? "Rytm" : "Pattern", selection: $pattern) {
                        ForEach(BreathPattern.allCases, id: \.self) { item in
                            Text(item.title(language: language)).tag(item)
                        }
                    }
                    .onChange(of: pattern) { _ in
                        stopTimer()
                    }

                    VStack(spacing: 8) {
                        Text(language == .pl ? currentPhase.namePL : currentPhase.nameEN)
                            .font(.headline)
                            .foregroundStyle(ArmoniaPalette.forestDark)
                        Text("\(secondsLeft) s")
                            .font(.system(size: 36, weight: .semibold, design: .rounded))
                            .foregroundStyle(ArmoniaPalette.gold)
                        Text(
                            language == .pl
                                ? "Ukończone cykle: \(cyclesCompleted)"
                                : "Completed cycles: \(cyclesCompleted)"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)

                    HStack {
                        Button(
                            isRunning
                                ? (language == .pl ? "Zatrzymaj" : "Pause")
                                : (language == .pl ? "Start" : "Start")
                        ) {
                            if isRunning {
                                isRunning = false
                            } else {
                                isRunning = true
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ArmoniaPalette.forestDark)

                        Spacer()

                        Button(language == .pl ? "Reset" : "Reset") {
                            stopTimer()
                            cyclesCompleted = 0
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Section(language == .pl ? "Dziennik wdzięczności (offline)" : "Gratitude journal (offline)") {
                    HStack {
                        TextField(
                            language == .pl ? "Za co dziś dziękujesz?" : "What are you grateful for today?",
                            text: $gratitudeText
                        )
                        Button(language == .pl ? "Zapisz" : "Save") {
                            store.add(text: gratitudeText)
                            gratitudeText = ""
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ArmoniaPalette.forestDark)
                    }

                    if store.entries.isEmpty {
                        Text(language == .pl ? "Brak wpisów." : "No entries yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.entries) { entry in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.text)
                                    .foregroundStyle(ArmoniaPalette.ink)
                                Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onDelete(perform: store.remove)
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(language == .pl ? "Medytacja" : "Meditation")
        .task(id: isRunning) {
            guard isRunning else { return }
            while isRunning {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard isRunning else { break }
                if secondsLeft > 1 {
                    secondsLeft -= 1
                } else {
                    let phases = pattern.phases
                    let nextIndex = (phaseIndex + 1) % phases.count
                    if nextIndex == 0 {
                        cyclesCompleted += 1
                    }
                    phaseIndex = nextIndex
                    secondsLeft = phases[nextIndex].seconds
                }
            }
        }
    }

    private func stopTimer() {
        isRunning = false
        phaseIndex = 0
        secondsLeft = pattern.phases.first?.seconds ?? 4
    }
}
