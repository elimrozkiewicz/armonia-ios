import SwiftUI

enum HabitGroup: String, Codable, CaseIterable {
    case morning
    case evening
    case daily
    case goals

    func label(language: AppLanguage) -> String {
        switch (self, language) {
        case (.morning, .pl): return "Poranna rutyna"
        case (.morning, .en): return "Morning routine"
        case (.evening, .pl): return "Wieczorna rutyna"
        case (.evening, .en): return "Evening routine"
        case (.daily, .pl): return "Codzienne nawyki"
        case (.daily, .en): return "Daily habits"
        case (.goals, .pl): return "Cele"
        case (.goals, .en): return "Goals"
        }
    }
}

struct HabitItem: Identifiable, Codable {
    let id: UUID
    var title: String
    var group: HabitGroup
    var doneToday: Bool
    var streak: Int

    init(
        id: UUID = UUID(),
        title: String,
        group: HabitGroup,
        doneToday: Bool = false,
        streak: Int = 0
    ) {
        self.id = id
        self.title = title
        self.group = group
        self.doneToday = doneToday
        self.streak = streak
    }
}

final class HabitsStore: ObservableObject {
    @AppStorage("habitsJSON") private var habitsJSON: String = ""
    @Published var items: [HabitItem] = []

    init() {
        load()
    }

    func add(title: String, group: HabitGroup) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.insert(HabitItem(title: trimmed, group: group), at: 0)
        save()
    }

    func toggle(id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].doneToday.toggle()
        if items[idx].doneToday {
            items[idx].streak += 1
        } else {
            items[idx].streak = max(0, items[idx].streak - 1)
        }
        save()
    }

    func resetDay() {
        for idx in items.indices {
            items[idx].doneToday = false
        }
        save()
    }

    func remove(at offsets: IndexSet, in group: HabitGroup) {
        let filtered = items.filter { $0.group == group }
        let ids = offsets.compactMap { idx -> UUID? in
            guard filtered.indices.contains(idx) else { return nil }
            return filtered[idx].id
        }
        items.removeAll { ids.contains($0.id) }
        save()
    }

    private func load() {
        guard !habitsJSON.isEmpty,
              let data = habitsJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([HabitItem].self, from: data) else {
            items = [
                HabitItem(title: "Szklanka wody po przebudzeniu", group: .morning, doneToday: false, streak: 2),
                HabitItem(title: "Telefon poza sypialnią", group: .evening, doneToday: false, streak: 1),
                HabitItem(title: "15 minut czytania", group: .daily, doneToday: false, streak: 3),
                HabitItem(title: "Stała pora snu przez cały miesiąc", group: .goals, doneToday: false, streak: 0)
            ]
            return
        }
        items = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            habitsJSON = String(decoding: data, as: UTF8.self)
        }
    }
}

struct HabitsView: View {
    let language: AppLanguage
    @StateObject private var store = HabitsStore()

    @State private var selectedGroup: HabitGroup = .morning
    @State private var newTitle = ""

    var body: some View {
        ZStack {
            ArmoniaPalette.sageBg.ignoresSafeArea()

            List {
                Section(language == .pl ? "Dodaj nawyk lub cel" : "Add habit or goal") {
                    Picker(language == .pl ? "Grupa" : "Group", selection: $selectedGroup) {
                        ForEach(HabitGroup.allCases, id: \.self) { group in
                            Text(group.label(language: language)).tag(group)
                        }
                    }

                    HStack {
                        TextField(
                            language == .pl ? "Np. Rozciąganie 5 min..." : "e.g. 5 min stretching...",
                            text: $newTitle
                        )
                        Button(language == .pl ? "Dodaj" : "Add") {
                            store.add(title: newTitle, group: selectedGroup)
                            newTitle = ""
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ArmoniaPalette.forestDark)
                    }

                    Button(language == .pl ? "Wyczyść odznaczenia na nowy dzień" : "Reset checkmarks for a new day") {
                        store.resetDay()
                    }
                    .font(.footnote)
                }

                ForEach(HabitGroup.allCases, id: \.self) { group in
                    let groupItems = store.items.filter { $0.group == group }
                    Section(group.label(language: language)) {
                        if groupItems.isEmpty {
                            Text(language == .pl ? "Brak wpisów." : "No items yet.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(groupItems) { item in
                                Button {
                                    store.toggle(id: item.id)
                                } label: {
                                    HStack {
                                        Image(systemName: item.doneToday ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(item.doneToday ? ArmoniaPalette.forestDark : ArmoniaPalette.gold)
                                        Text(item.title)
                                            .strikethrough(item.doneToday)
                                            .foregroundStyle(ArmoniaPalette.ink)
                                        Spacer()
                                        Text("🔥 \(item.streak)")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(ArmoniaPalette.forestDark)
                                    }
                                }
                            }
                            .onDelete { offsets in
                                store.remove(at: offsets, in: group)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(language == .pl ? "Nawyki i rutyny" : "Habits & Routines")
    }
}
