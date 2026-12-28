import SwiftUI

enum ArmoniaCategory: String, CaseIterable, Identifiable {
    case finances
    case meditation
    case habits
    case diet
    case movement

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch (self, language) {
        case (.finances, .pl): return "Finanse"
        case (.finances, .en): return "Finances"
        case (.meditation, .pl): return "Medytacja"
        case (.meditation, .en): return "Meditation"
        case (.habits, .pl): return "Nawyki i rutyny"
        case (.habits, .en): return "Habits & Routines"
        case (.diet, .pl): return "Dieta"
        case (.diet, .en): return "Diet"
        case (.movement, .pl): return "Ruch"
        case (.movement, .en): return "Movement"
        }
    }

    func items(language: AppLanguage) -> [String] {
        switch (self, language) {
        case (.finances, .pl):
            return ["Budżet miesięczny", "Wydatki i zarobki", "Koszty stałe", "Oszczędności"]
        case (.finances, .en):
            return ["Monthly budget", "Expenses & income", "Fixed costs", "Savings"]
        case (.meditation, .pl):
            return ["Relaks i oddech", "Muzyka", "Wdzięczność", "Manifestacje", "Cytaty"]
        case (.meditation, .en):
            return ["Relax & breath", "Music", "Gratitude", "Manifestations", "Quotes"]
        case (.habits, .pl):
            return ["Poranna rutyna", "Wieczorna rutyna", "Codzienne nawyki", "Cele"]
        case (.habits, .en):
            return ["Morning routine", "Evening routine", "Daily habits", "Goals"]
        case (.diet, .pl):
            return ["Kalkulatory PPM / PAL / CMP / BMI / WHR", "Przepisy i import", "Planer posiłków", "Lista zakupów", "Makro i mikro", "Woda"]
        case (.diet, .en):
            return ["BMR / PAL / TDEE / BMI / WHR calculators", "Recipes & import", "Meal planner", "Shopping list", "Macros & micros", "Water"]
        case (.movement, .pl):
            return ["Kroki", "Treningi gotowe", "Treningi własne", "Planer ruchu"]
        case (.movement, .en):
            return ["Steps", "Preset workouts", "Custom workouts", "Movement planner"]
        }
    }
}

struct CategoryDetailView: View {
    let category: ArmoniaCategory
    let language: AppLanguage

    @State private var checked: Set<String> = []

    var body: some View {
        ZStack {
            ArmoniaPalette.sageBg.ignoresSafeArea()

            List {
                if category == .finances {
                    Section {
                        NavigationLink {
                            FinanceView(language: language)
                        } label: {
                            Label(
                                language == .pl ? "Otwórz budżet i rejestr wpisów" : "Open budget & entries log",
                                systemImage: "wallet.pass"
                            )
                            .foregroundStyle(ArmoniaPalette.forestDark)
                        }
                    }
                }

                if category == .diet {
                    Section {
                        NavigationLink {
                            DietPlannerView(language: language)
                        } label: {
                            Label(
                                language == .pl ? "Planer posiłków i lista zakupów" : "Meal planner & shopping list",
                                systemImage: "fork.knife"
                            )
                            .foregroundStyle(ArmoniaPalette.forestDark)
                        }

                        NavigationLink {
                            DietCalculatorsView(language: language)
                        } label: {
                            Label(
                                language == .pl ? "Kalkulatory PPM / PAL / CMP / BMI / WHR" : "BMR / PAL / TDEE / BMI / WHR calculators",
                                systemImage: "function"
                            )
                            .foregroundStyle(ArmoniaPalette.forestDark)
                        }
                    }
                }

                if category == .meditation {
                    Section {
                        NavigationLink {
                            MeditationView(language: language)
                        } label: {
                            Label(
                                language == .pl ? "Timer oddechu i wdzięczność" : "Breathing timer & gratitude",
                                systemImage: "sparkles"
                            )
                            .foregroundStyle(ArmoniaPalette.forestDark)
                        }
                    }
                }

                if category == .habits {
                    Section {
                        NavigationLink {
                            HabitsView(language: language)
                        } label: {
                            Label(
                                language == .pl ? "Rutyny, nawyki i cele" : "Routines, habits & goals",
                                systemImage: "checklist"
                            )
                            .foregroundStyle(ArmoniaPalette.forestDark)
                        }
                    }
                }

                if category == .movement {
                    Section {
                        NavigationLink {
                            MovementView(language: language)
                        } label: {
                            Label(
                                language == .pl ? "Treningi i planer ruchu" : "Workouts & movement planner",
                                systemImage: "figure.walk"
                            )
                            .foregroundStyle(ArmoniaPalette.forestDark)
                        }
                    }
                }

                Section(language == .pl ? "Moduły (offline)" : "Modules (offline)") {
                    ForEach(category.items(language: language), id: \.self) { item in
                        Button {
                            if checked.contains(item) {
                                checked.remove(item)
                            } else {
                                checked.insert(item)
                            }
                        } label: {
                            HStack {
                                Image(systemName: checked.contains(item) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(checked.contains(item) ? ArmoniaPalette.forestDark : ArmoniaPalette.gold)
                                Text(item)
                                    .foregroundStyle(ArmoniaPalette.ink)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(category.title(language: language))
    }
}
