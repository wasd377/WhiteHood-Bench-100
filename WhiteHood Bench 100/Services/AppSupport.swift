//
//  AppSupport.swift
//  WhiteHood Bench 100
//
//  Общие помощники: логирование, внешние ссылки, локализация, формулы 1ПМ.
//

import Foundation
import os

enum AppLog {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.FGU.WHBenchPress"
    static let data = Logger(subsystem: subsystem, category: "data")
    static let lifecycle = Logger(subsystem: subsystem, category: "lifecycle")
    static let reminders = Logger(subsystem: subsystem, category: "reminders")
    static let diagnostics = Logger(subsystem: subsystem, category: "diagnostics")
}

enum AppLinks {
    /// Разборы техники жима на YouTube-канале «Белый Капюшон».
    static let youtube = URL(string: "https://www.youtube.com/@WhiteHood")!
    /// Инвентарь для тренировок.
    static let shop = URL(string: "https://kuchumov.shop/?utm_source=whitehood_ios&utm_medium=app&utm_campaign=more_tab")!
    /// Страница приложения в App Store (используется в тексте «поделиться»).
    static let appStore = URL(string: "https://apps.apple.com/app/id6477530082")!
}

/// Локализованная строка с форматированием (ключи — русские исходные строки).
func L(_ key: String, _ args: CVarArg...) -> String {
    let format = NSLocalizedString(key, comment: "")
    return args.isEmpty ? format : String(format: format, locale: Locale.current, arguments: args)
}

enum ProgramMath {
    static let totalDays = 56
    static let totalWorkouts = 16
    
    /// Среднее формул Эпли и Бржыцки — так же, как на экране «Прогресс».
    static func estimatedMax(weight: Double, reps: Int) -> Double {
        let r = Double(max(reps, 1))
        let brzycki = weight * 36 / max(37 - r, 1)
        let epley = weight * (1 + r / 30)
        return (brzycki + epley) / 2
    }
    
    static func format(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale.current
        f.maximumFractionDigits = 1
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value)
    }
}
