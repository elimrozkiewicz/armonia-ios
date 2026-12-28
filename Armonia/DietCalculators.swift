import Foundation

enum BiologicalSex: String, CaseIterable {
    case female
    case male
}

enum ActivityLevel: Double, CaseIterable {
    case sedentary = 1.2
    case light = 1.375
    case moderate = 1.55
    case active = 1.725
    case veryActive = 1.9

    var labelPL: String {
        switch self {
        case .sedentary: return "Niska (siedzący tryb)"
        case .light: return "Lekka (1–3 treningi/tydz.)"
        case .moderate: return "Umiarkowana (3–5 treningów/tydz.)"
        case .active: return "Wysoka (6–7 treningów/tydz.)"
        case .veryActive: return "Bardzo wysoka"
        }
    }
}

enum DietCalculators {
    // Podstawowa przemiana materii (Mifflin-St Jeor)
    static func ppm(weightKg: Double, heightCm: Double, ageYears: Int, sex: BiologicalSex) -> Double {
        let base = (10 * weightKg) + (6.25 * heightCm) - (5 * Double(ageYears))
        switch sex {
        case .male: return base + 5
        case .female: return base - 161
        }
    }

    // Współczynnik aktywności fizycznej (PAL)
    static func pal(level: ActivityLevel) -> Double {
        level.rawValue
    }

    // Całkowita przemiana materii (CMP / TDEE)
    static func cmp(weightKg: Double, heightCm: Double, ageYears: Int, sex: BiologicalSex, level: ActivityLevel) -> Double {
        ppm(weightKg: weightKg, heightCm: heightCm, ageYears: ageYears, sex: sex) * pal(level: level)
    }

    // Wskaźnik masy ciała (BMI)
    static func bmi(weightKg: Double, heightCm: Double) -> Double {
        let meters = heightCm / 100.0
        guard meters > 0 else { return 0 }
        return weightKg / (meters * meters)
    }

    // Wskaźnik talia-biodra (WHR)
    static func whr(waistCm: Double, hipCm: Double) -> Double {
        guard hipCm > 0 else { return 0 }
        return waistCm / hipCm
    }
}
