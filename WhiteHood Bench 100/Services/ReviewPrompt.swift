//
//  ReviewPrompt.swift
//  WhiteHood Bench 100
//
//  Запрос оценки в App Store: один раз на версию и только после завершения 8 недель.
//

import Foundation

enum ReviewPrompt {
    private static let lastVersionKey = "ReviewRequestedForVersion"
    
    private static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }
    
    /// true, если пользователь завершил программу (16 тренировок или 56 дней) и
    /// в этой версии приложения мы ещё не просили оценку.
    static func shouldRequest(completedWorkouts: Int, dayNumber: Int) -> Bool {
        let finished = completedWorkouts >= ProgramMath.totalWorkouts || dayNumber > ProgramMath.totalDays
        guard finished, completedWorkouts > 0 else { return false }
        return UserDefaults.standard.string(forKey: lastVersionKey) != currentVersion
    }
    
    static func markRequested() {
        UserDefaults.standard.set(currentVersion, forKey: lastVersionKey)
    }
}
