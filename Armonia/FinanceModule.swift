import SwiftUI

enum FinanceEntryType: String, Codable, CaseIterable {
    case expense
    case income
}

struct FinanceEntry: Identifiable, Codable {
    let id: UUID
    var title: String
    var amount: Double
    var type: FinanceEntryType
    var isFixed: Bool
    var date: Date

    init(
        id: UUID = UUID(),
        title: String,
        amount: Double,
        type: FinanceEntryType,
        isFixed: Bool = false,
        date: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.type = type
        self.isFixed = isFixed
        self.date = date
    }
}

final class FinanceStore: ObservableObject {
    @AppStorage("financeBudgetPLN") var monthlyBudget: Double = 4000
    @AppStorage("financeEntriesJSON") private var entriesJSON: String = ""

    @Published var entries: [FinanceEntry] = []

    init() {
        load()
    }

    func add(title: String, amount: Double, type: FinanceEntryType, isFixed: Bool) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, amount > 0 else { return }
        entries.insert(
            FinanceEntry(title: trimmed, amount: amount, type: type, isFixed: isFixed),
            at: 0
        )
        save()
    }

    func remove(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        save()
    }

    var totalIncome: Double {
        entries.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }

    var totalExpenses: Double {
        entries.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    var balance: Double {
        totalIncome - totalExpenses
    }

    var remainingBudget: Double {
        monthlyBudget - totalExpenses
    }

    private func load() {
        guard !entriesJSON.isEmpty,
              let data = entriesJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([FinanceEntry].self, from: data) else {
            entries = [
                FinanceEntry(title: "Czynsz i media", amount: 1800, type: .expense, isFixed: true),
                FinanceEntry(title: "Wypłata", amount: 5200, type: .income, isFixed: true)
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

struct FinanceView: View {
    let language: AppLanguage
    @StateObject private var store = FinanceStore()

    @State private var budgetText: String = ""
    @State private var titleText: String = ""
    @State private var amountText: String = ""
    @State private var entryType: FinanceEntryType = .expense
    @State private var isFixed: Bool = false

    private var currency: String {
        language == .pl ? "PLN" : "EUR"
    }

    var body: some View {
        ZStack {
            ArmoniaPalette.sageBg.ignoresSafeArea()

            List {
                Section(language == .pl ? "Podsumowanie miesiąca" : "Monthly summary") {
                    summaryRow(
                        title: language == .pl ? "Budżet wydatków" : "Expense budget",
                        value: formatAmount(store.monthlyBudget),
                        color: ArmoniaPalette.forestDark
                    )
                    summaryRow(
                        title: language == .pl ? "Dochody" : "Income",
                        value: formatAmount(store.totalIncome),
                        color: ArmoniaPalette.skyBlue
                    )
                    summaryRow(
                        title: language == .pl ? "Wydatki" : "Expenses",
                        value: formatAmount(store.totalExpenses),
                        color: ArmoniaPalette.ink
                    )
                    summaryRow(
                        title: language == .pl ? "Saldo (dochody − wydatki)" : "Balance (income − expenses)",
                        value: formatAmount(store.balance),
                        color: store.balance >= 0 ? ArmoniaPalette.forestDark : .red
                    )
                    summaryRow(
                        title: language == .pl ? "Pozostało z budżetu" : "Remaining budget",
                        value: formatAmount(store.remainingBudget),
                        color: store.remainingBudget >= 0 ? ArmoniaPalette.gold : .red
                    )

                    HStack {
                        TextField(
                            language == .pl ? "Nowy budżet" : "New budget",
                            text: $budgetText
                        )
                        .keyboardType(.decimalPad)

                        Button(language == .pl ? "Zapisz" : "Save") {
                            if let parsed = parseAmount(budgetText), parsed > 0 {
                                store.monthlyBudget = parsed
                                budgetText = ""
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ArmoniaPalette.forestDark)
                    }
                }

                Section(language == .pl ? "Nowy wpis" : "New entry") {
                    Picker(language == .pl ? "Typ" : "Type", selection: $entryType) {
                        Text(language == .pl ? "Wydatek" : "Expense").tag(FinanceEntryType.expense)
                        Text(language == .pl ? "Dochód" : "Income").tag(FinanceEntryType.income)
                    }
                    .pickerStyle(.segmented)

                    TextField(
                        language == .pl ? "Nazwa (np. Zakupy, Czynsz)" : "Title (e.g. Groceries, Rent)",
                        text: $titleText
                    )

                    TextField(
                        language == .pl ? "Kwota" : "Amount",
                        text: $amountText
                    )
                    .keyboardType(.decimalPad)

                    Toggle(language == .pl ? "Koszt / wpływ stały" : "Fixed item", isOn: $isFixed)

                    Button(language == .pl ? "Dodaj do rejestru" : "Add entry") {
                        guard let amount = parseAmount(amountText) else { return }
                        store.add(title: titleText, amount: amount, type: entryType, isFixed: isFixed)
                        titleText = ""
                        amountText = ""
                        isFixed = false
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ArmoniaPalette.forestDark)
                }

                Section(language == .pl ? "Wpisy (offline)" : "Entries (offline)") {
                    if store.entries.isEmpty {
                        Text(language == .pl ? "Brak wpisów." : "No entries yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.entries) { entry in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.title)
                                        .foregroundStyle(ArmoniaPalette.ink)
                                    Text(entry.isFixed
                                         ? (language == .pl ? "Stały" : "Fixed")
                                         : (language == .pl ? "Zmienny" : "Variable"))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(entry.type == .income ? "+" : "−")\(formatAmount(entry.amount))")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(entry.type == .income ? ArmoniaPalette.skyBlue : ArmoniaPalette.forestDark)
                            }
                        }
                        .onDelete(perform: store.remove)
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(language == .pl ? "Finanse" : "Finances")
    }

    private func summaryRow(title: String, value: String, color: Color) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(ArmoniaPalette.ink)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
        }
    }

    private func parseAmount(_ raw: String) -> Double? {
        Double(raw.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }

    private func formatAmount(_ value: Double) -> String {
        String(format: "%.2f %@", value, currency)
    }
}
