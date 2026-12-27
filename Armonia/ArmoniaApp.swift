import SwiftUI

@main
struct ArmoniaApp: App {
    @AppStorage("appLanguage") private var languageRaw: String = "pl"
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                if showSplash {
                    SplashView {
                        withAnimation(.easeOut(duration: 0.45)) {
                            showSplash = false
                        }
                    }
                } else {
                    HomeView(language: AppLanguage(rawValue: languageRaw) ?? .pl) { newLang in
                        languageRaw = newLang.rawValue
                    }
                }
            }
            .preferredColorScheme(.light)
        }
    }
}

enum AppLanguage: String, CaseIterable {
    case pl, en

    var label: String {
        switch self {
        case .pl: return "PL"
        case .en: return "EN"
        }
    }
}

enum ArmoniaPalette {
    static let forestDark = Color(red: 0.07, green: 0.22, blue: 0.18)   // butelkowa zieleń
    static let sageBg     = Color(red: 0.86, green: 0.91, blue: 0.87)   // szałwia
    static let cardBg     = Color(red: 0.96, green: 0.98, blue: 0.97)
    static let skyBlue    = Color(red: 0.36, green: 0.62, blue: 0.78)   // błękit
    static let gold       = Color(red: 0.82, green: 0.65, blue: 0.28)   // złoty akcent
    static let ink        = Color(red: 0.09, green: 0.16, blue: 0.14)
}

struct SplashView: View {
    let onFinish: () -> Void
    private let fullText = "vivir en armonía"
    @State private var visibleCount = 0

    var body: some View {
        ZStack {
            ArmoniaPalette.forestDark.ignoresSafeArea()

            VStack(spacing: 12) {
                Text(String(fullText.prefix(visibleCount)))
                    .font(.system(size: 32, weight: .medium, design: .serif))
                    .foregroundStyle(ArmoniaPalette.gold)
                    .tracking(0.8)

                Rectangle()
                    .fill(ArmoniaPalette.gold.opacity(0.6))
                    .frame(width: 72, height: 1.5)
            }
        }
        .task {
            for i in 1...fullText.count {
                try? await Task.sleep(nanoseconds: 85_000_000)
                visibleCount = i
            }
            try? await Task.sleep(nanoseconds: 700_000_000)
            onFinish()
        }
    }
}

struct WeekEntry: Identifiable {
    let id = UUID()
    let dayOffset: Int
    var title: String
    var category: String
    var done: Bool
}

struct HomeView: View {
    let language: AppLanguage
    let onLanguageChange: (AppLanguage) -> Void

    @AppStorage("waterGlasses") private var waterGlasses = 0
    @AppStorage("stepCount") private var stepCount = 0
    @AppStorage("quoteFavorite") private var quoteFavorite = false

    @State private var showMenu = false
    @State private var showSettings = false
    @State private var selectedCategory: String? = nil
    @State private var selectedDayOffset = 0
    @State private var newEntryText = ""
    @State private var entries: [WeekEntry] = [
        WeekEntry(dayOffset: 0, title: "Poranna rutyna", category: "Nawyki", done: false),
        WeekEntry(dayOffset: 0, title: "Wieczorna wdzięczność", category: "Medytacja", done: false)
    ]

    private let categories = [
        ("Finanse", "Finances"),
        ("Medytacja", "Meditation"),
        ("Nawyki i rutyny", "Habits & Routines"),
        ("Dieta", "Diet"),
        ("Ruch", "Movement")
    ]

    private var quoteText: String {
        language == .pl
            ? "Małe, spokojne kroki powtarzane codziennie budują trwałą równowagę."
            : "Small, calm steps repeated daily build lasting balance."
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ArmoniaPalette.sageBg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        // Szeroki kafelek: cytat motywacyjny
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(language == .pl ? "Cytat dnia" : "Quote of the day")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(ArmoniaPalette.forestDark.opacity(0.75))
                                Spacer()
                                Button {
                                    quoteFavorite.toggle()
                                } label: {
                                    Image(systemName: quoteFavorite ? "bookmark.fill" : "bookmark")
                                        .foregroundStyle(ArmoniaPalette.gold)
                                }
                            }
                            Text("„\(quoteText)”")
                                .font(.body.italic())
                                .foregroundStyle(ArmoniaPalette.ink)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ArmoniaPalette.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        // Dwa kafelki obok siebie: woda (lewo) i kroki (prawo)
                        HStack(spacing: 12) {
                            metricCard(
                                title: language == .pl ? "Woda" : "Water",
                                value: "\(waterGlasses)/8",
                                accent: ArmoniaPalette.skyBlue,
                                onMinus: { waterGlasses = max(0, waterGlasses - 1) },
                                onPlus: { waterGlasses += 1 },
                                plusLabel: "+1"
                            )
                            metricCard(
                                title: language == .pl ? "Kroki" : "Steps",
                                value: "\(stepCount)",
                                accent: ArmoniaPalette.forestDark,
                                onMinus: { stepCount = max(0, stepCount - 500) },
                                onPlus: { stepCount += 500 },
                                plusLabel: "+500"
                            )
                        }

                        // Edytowalny kalendarz na najbliższy tydzień
                        VStack(alignment: .leading, spacing: 12) {
                            Text(language == .pl ? "Kalendarz — najbliższy tydzień" : "Calendar — next 7 days")
                                .font(.headline)
                                .foregroundStyle(ArmoniaPalette.forestDark)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(0..<7, id: \.self) { offset in
                                        let date = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
                                        let isSelected = offset == selectedDayOffset
                                        let dayCount = entries.filter { $0.dayOffset == offset }.count

                                        Button {
                                            selectedDayOffset = offset
                                        } label: {
                                            VStack(spacing: 4) {
                                                Text(date.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: language.rawValue))))
                                                    .font(.caption2)
                                                Text(date.formatted(.dateTime.day()))
                                                    .font(.subheadline.bold())
                                                Circle()
                                                    .fill(dayCount > 0 ? ArmoniaPalette.gold : Color.clear)
                                                    .frame(width: 6, height: 6)
                                            }
                                            .padding(.vertical, 8)
                                            .padding(.horizontal, 12)
                                            .background(isSelected ? ArmoniaPalette.forestDark : ArmoniaPalette.sageBg)
                                            .foregroundStyle(isSelected ? .white : ArmoniaPalette.ink)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                        }
                                    }
                                }
                            }

                            HStack {
                                TextField(
                                    language == .pl ? "Dodaj wpis lub zadanie..." : "Add entry or task...",
                                    text: $newEntryText
                                )
                                .textFieldStyle(.roundedBorder)

                                Button(language == .pl ? "Dodaj" : "Add") {
                                    let trimmed = newEntryText.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !trimmed.isEmpty else { return }
                                    entries.append(WeekEntry(dayOffset: selectedDayOffset, title: trimmed, category: selectedCategory ?? "Ogólne", done: false))
                                    newEntryText = ""
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(ArmoniaPalette.forestDark)
                            }

                            let dayEntries = entries.indices.filter { entries[$0].dayOffset == selectedDayOffset }
                            if dayEntries.isEmpty {
                                Text(language == .pl ? "Brak wpisów na ten dzień." : "No entries for this day.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(dayEntries, id: \.self) { idx in
                                    HStack {
                                        Button {
                                            entries[idx].done.toggle()
                                        } label: {
                                            Image(systemName: entries[idx].done ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(entries[idx].done ? ArmoniaPalette.forestDark : ArmoniaPalette.gold)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(entries[idx].title)
                                                .strikethrough(entries[idx].done)
                                                .foregroundStyle(ArmoniaPalette.ink)
                                            Text(entries[idx].category)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .padding(10)
                                    .background(ArmoniaPalette.sageBg.opacity(0.6))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                        .padding(16)
                        .background(ArmoniaPalette.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(16)
                }
            }
            .toolbarBackground(ArmoniaPalette.forestDark, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(categories, id: \.0) { pl, en in
                            Button(language == .pl ? pl : en) {
                                selectedCategory = language == .pl ? pl : en
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal")
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text(selectedCategory ?? "Armonía")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(ArmoniaPalette.gold)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 10) {
                        Button(language == .pl ? "EN" : "PL") {
                            onLanguageChange(language == .pl ? .en : .pl)
                        }
                        .font(.caption.bold())

                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsPlaceholderView(language: language)
            }
        }
    }

    private func metricCard(
        title: String,
        value: String,
        accent: Color,
        onMinus: @escaping () -> Void,
        onPlus: @escaping () -> Void,
        plusLabel: String
    ) -> some View {
        VStack(spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ArmoniaPalette.ink)
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(accent)
            HStack(spacing: 10) {
                Button("−", action: onMinus)
                    .buttonStyle(.bordered)
                Button(plusLabel, action: onPlus)
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(ArmoniaPalette.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct SettingsPlaceholderView: View {
    let language: AppLanguage
    @AppStorage("silentMode") private var silentMode = false
    @AppStorage("dndEnabled") private var dndEnabled = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section(language == .pl ? "Powiadomienia" : "Notifications") {
                    Toggle(language == .pl ? "Tryb cichy (wyłącza wszystkie)" : "Silent mode (disables all)", isOn: $silentMode)
                    Toggle(language == .pl ? "Nie przeszkadzać (bez dźwięku)" : "Do Not Disturb (silent delivery)", isOn: $dndEnabled)
                }
                Section(language == .pl ? "Kopia zapasowa" : "Backup") {
                    Text(language == .pl ? "Szyfrowany eksport hasłem (AES-GCM) dodamy w kolejnym kroku." : "Password-encrypted export (AES-GCM) coming next.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(language == .pl ? "Ustawienia" : "Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(language == .pl ? "Gotowe" : "Done") { dismiss() }
                }
            }
        }
    }
}
