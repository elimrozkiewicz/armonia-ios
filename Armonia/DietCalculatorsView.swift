import SwiftUI

struct DietCalculatorsView: View {
    let language: AppLanguage

    @State private var sex: BiologicalSex = .female
    @State private var ageYears: String = "30"
    @State private var weightKg: String = "65"
    @State private var heightCm: String = "170"
    @State private var waistCm: String = "72"
    @State private var hipCm: String = "96"
    @State private var activity: ActivityLevel = .moderate

    private var ageValue: Int { Int(ageYears) ?? 0 }
    private var weightValue: Double { Double(weightKg.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var heightValue: Double { Double(heightCm.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var waistValue: Double { Double(waistCm.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var hipValue: Double { Double(hipCm.replacingOccurrences(of: ",", with: ".")) ?? 0 }

    private var ppmResult: Double {
        DietCalculators.ppm(weightKg: weightValue, heightCm: heightValue, ageYears: ageValue, sex: sex)
    }

    private var cmpResult: Double {
        DietCalculators.cmp(weightKg: weightValue, heightCm: heightValue, ageYears: ageValue, sex: sex, level: activity)
    }

    private var bmiResult: Double {
        DietCalculators.bmi(weightKg: weightValue, heightCm: heightValue)
    }

    private var whrResult: Double {
        DietCalculators.whr(waistCm: waistValue, hipCm: hipValue)
    }

    var body: some View {
        ZStack {
            ArmoniaPalette.sageBg.ignoresSafeArea()

            Form {
                Section(language == .pl ? "Twoje dane" : "Your metrics") {
                    Picker(language == .pl ? "Płeć" : "Sex", selection: $sex) {
                        Text(language == .pl ? "Kobieta" : "Female").tag(BiologicalSex.female)
                        Text(language == .pl ? "Mężczyzna" : "Male").tag(BiologicalSex.male)
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text(language == .pl ? "Wiek (lata)" : "Age (years)")
                        Spacer()
                        TextField("30", text: $ageYears)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    HStack {
                        Text(language == .pl ? "Waga (kg)" : "Weight (kg)")
                        Spacer()
                        TextField("65", text: $weightKg)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    HStack {
                        Text(language == .pl ? "Wzrost (cm)" : "Height (cm)")
                        Spacer()
                        TextField("170", text: $heightCm)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    HStack {
                        Text(language == .pl ? "Talia (cm)" : "Waist (cm)")
                        Spacer()
                        TextField("72", text: $waistCm)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    HStack {
                        Text(language == .pl ? "Biodra (cm)" : "Hips (cm)")
                        Spacer()
                        TextField("96", text: $hipCm)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    Picker(language == .pl ? "Aktywność (PAL)" : "Activity (PAL)", selection: $activity) {
                        ForEach(ActivityLevel.allCases, id: \.self) { level in
                            Text("\(level.labelPL) (\(String(format: "%.3f", level.rawValue)))").tag(level)
                        }
                    }
                }

                Section(language == .pl ? "Wyniki" : "Results") {
                    resultRow(
                        label: language == .pl ? "PPM (spoczynkowe)" : "BMR (resting)",
                        value: "\(Int(ppmResult.rounded())) kcal"
                    )
                    resultRow(
                        label: language == .pl ? "PAL (aktywność)" : "PAL (factor)",
                        value: String(format: "%.3f", DietCalculators.pal(level: activity))
                    )
                    resultRow(
                        label: language == .pl ? "CMP (dzienne zapotrzebowanie)" : "TDEE (daily target)",
                        value: "\(Int(cmpResult.rounded())) kcal"
                    )
                    resultRow(
                        label: "BMI",
                        value: String(format: "%.1f", bmiResult)
                    )
                    resultRow(
                        label: "WHR",
                        value: String(format: "%.2f", whrResult)
                    )
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(language == .pl ? "Kalkulatory diety" : "Diet Calculators")
    }

    private func resultRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(ArmoniaPalette.ink)
            Spacer()
            Text(value)
                .font(.headline)
                .foregroundStyle(ArmoniaPalette.forestDark)
        }
    }
}
