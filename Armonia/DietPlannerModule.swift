import SwiftUI

enum MealSlot: String, Codable, CaseIterable {
    case breakfast
    case lunch
    case dinner
    case snack

    func label(language: AppLanguage) -> String {
        switch (self, language) {
        case (.breakfast, .pl): return "Śniadanie"
        case (.breakfast, .en): return "Breakfast"
        case (.lunch, .pl): return "Obiad"
        case (.lunch, .en): return "Lunch"
        case (.dinner, .pl): return "Kolacja"
        case (.dinner, .en): return "Dinner"
        case (.snack, .pl): return "Przekąska"
        case (.snack, .en): return "Snack"
        }
    }
}

struct MealPlanItem: Identifiable, Codable {
    let id: UUID
    let dayOffset: Int
    var slot: MealSlot
    var title: String
    var kcal: Int

    init(id: UUID = UUID(), dayOffset: Int, slot: MealSlot, title: String, kcal: Int) {
        self.id = id
        self.dayOffset = dayOffset
        self.slot = slot
        self.title = title
        self.kcal = kcal
    }
}

struct ShoppingItem: Identifiable, Codable {
    let id: UUID
    var name: String
    var checked: Bool

    init(id: UUID = UUID(), name: String, checked: Bool = false) {
        self.id = id
        self.name = name
        self.checked = checked
    }
}

final class DietPlannerStore: ObservableObject {
    @AppStorage("dietMealsJSON") private var mealsJSON: String = ""
    @AppStorage("dietShoppingJSON") private var shoppingJSON: String = ""

    @Published var meals: [MealPlanItem] = []
    @Published var shopping: [ShoppingItem] = []

    init() {
        load()
    }

    func addMeal(dayOffset: Int, slot: MealSlot, title: String, kcal: Int) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        meals.append(MealPlanItem(dayOffset: dayOffset, slot: slot, title: trimmed, kcal: max(0, kcal)))
        saveMeals()
    }

    func removeMeal(at offsets: IndexSet) {
        meals.remove(atOffsets: offsets)
        saveMeals()
    }

    func addShopping(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        shopping.insert(ShoppingItem(name: trimmed, checked: false), at: 0)
        saveShopping()
    }

    func toggleShopping(id: UUID) {
        guard let idx = shopping.firstIndex(where: { $0.id == id }) else { return }
        shopping[idx].checked.toggle()
        saveShopping()
    }

    func removeShopping(at offsets: IndexSet) {
        shopping.remove(atOffsets: offsets)
        saveShopping()
    }

    func totalKcal(for dayOffset: Int) -> Int {
        meals.filter { $0.dayOffset == dayOffset }.reduce(0) { $0 + $1.kcal }
    }

    private func load() {
        if !mealsJSON.isEmpty,
           let data = mealsJSON.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([MealPlanItem].self, from: data) {
            meals = decoded
        } else {
            meals = [
                MealPlanItem(dayOffset: 0, slot: .breakfast, title: "Owsianka z borówkami", kcal: 420),
                MealPlanItem(dayOffset: 0, slot: .lunch, title: "Łosoś, komosa i warzywa", kcal: 610)
            ]
        }

        if !shoppingJSON.isEmpty,
           let data = shoppingJSON.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([ShoppingItem].self, from: data) {
            shopping = decoded
        } else {
            shopping = [
                ShoppingItem(name: "Awokado", checked: false),
                ShoppingItem(name: "Jogurt naturalny", checked: false)
            ]
        }
    }

    private func saveMeals() {
        if let data = try? JSONEncoder().encode(meals) {
            mealsJSON = String(decoding: data, as: UTF8.self)
        }
    }

    private func saveShopping() {
        if let data = try? JSONEncoder().encode(shopping) {
            shoppingJSON = String(decoding: data, as: UTF8.self)
        }
    }
}

struct DietPlannerView: View {
    let language: AppLanguage
    @StateObject private var store = DietPlannerStore()

    @State private var selectedDayOffset = 0
    @State private var slot: MealSlot = .breakfast
    @State private var mealTitle = ""
    @State private var mealKcal = "400"
    @State private var shoppingText = ""

    var body: some View {
        ZStack {
            ArmoniaPalette.sageBg.ignoresSafeArea()

            List {
                Section(language == .pl ? "Dzień i kalorie" : "Day & calories") {
                    Picker(language == .pl ? "Dzień" : "Day", selection: $selectedDayOffset) {
                        ForEach(0..<7, id: \.self) { offset in
                            let date = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
                            Text(date.formatted(.dateTime.weekday(.abbreviated).day().locale(Locale(identifier: language.rawValue)))).tag(offset)
                        }
                    }
                    .pickerStyle(.menu)

                    HStack {
                        Text(language == .pl ? "Suma dnia" : "Daily total")
                        Spacer()
                        Text("\(store.totalKcal(for: selectedDayOffset)) kcal")
                            .font(.headline)
                            .foregroundStyle(ArmoniaPalette.forestDark)
                    }

                    NavigationLink {
                        DietCalculatorsView(language: language)
                    } label: {
                        Label(
                            language == .pl ? "Kalkulatory PPM / PAL / CMP / BMI / WHR" : "BMR / PAL / TDEE / BMI / WHR calculators",
                            systemImage: "function"
                        )
                    }
                }

                Section(language == .pl ? "Dodaj posiłek" : "Add meal") {
                    Picker(language == .pl ? "Pora" : "Slot", selection: $slot) {
                        ForEach(MealSlot.allCases, id: \.self) { item in
                            Text(item.label(language: language)).tag(item)
                        }
                    }
                    TextField(language == .pl ? "Nazwa posiłku" : "Meal name", text: $mealTitle)
                    TextField("kcal", text: $mealKcal)
                        .keyboardType(.numberPad)

                    Button(language == .pl ? "Dodaj do planu" : "Add to plan") {
                        let kcal = Int(mealKcal) ?? 0
                        store.addMeal(dayOffset: selectedDayOffset, slot: slot, title: mealTitle, kcal: kcal)
                        mealTitle = ""
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ArmoniaPalette.forestDark)
                }

                Section(language == .pl ? "Plan posiłków (offline)" : "Meal plan (offline)") {
                    let dayMeals = store.meals.filter { $0.dayOffset == selectedDayOffset }
                    if dayMeals.isEmpty {
                        Text(language == .pl ? "Brak posiłków na ten dzień." : "No meals for this day.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(dayMeals) { meal in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(meal.title)
                                        .foregroundStyle(ArmoniaPalette.ink)
                                    Text(meal.slot.label(language: language))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(meal.kcal) kcal")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(ArmoniaPalette.forestDark)
                            }
                        }
                        .onDelete { offsets in
                            let idsToDelete = offsets.compactMap { idx -> UUID? in
                                guard dayMeals.indices.contains(idx) else { return nil }
                                return dayMeals[idx].id
                            }
                            let indicesInStore = IndexSet(store.meals.enumerated().compactMap { i, item in
                                idsToDelete.contains(item.id) ? i : nil
                            })
                            store.removeMeal(at: indicesInStore)
                        }
                    }
                }

                Section(language == .pl ? "Lista zakupów (offline)" : "Shopping list (offline)") {
                    HStack {
                        TextField(language == .pl ? "Nowy produkt..." : "New item...", text: $shoppingText)
                        Button(language == .pl ? "Dodaj" : "Add") {
                            store.addShopping(name: shoppingText)
                            shoppingText = ""
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ArmoniaPalette.forestDark)
                    }

                    ForEach(store.shopping) { item in
                        Button {
                            store.toggleShopping(id: item.id)
                        } label: {
                            HStack {
                                Image(systemName: item.checked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(item.checked ? ArmoniaPalette.forestDark : ArmoniaPalette.gold)
                                Text(item.name)
                                    .strikethrough(item.checked)
                                    .foregroundStyle(ArmoniaPalette.ink)
                            }
                        }
                    }
                    .onDelete(perform: store.removeShopping)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(language == .pl ? "Dieta" : "Diet")
    }
}
