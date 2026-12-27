//
//  WorkoutReminder.swift
//  WhiteHood Bench 100
//
//  Локальное напоминание о следующей тренировке после 2 дней отдыха.
//

import Foundation
import UserNotifications

enum WorkoutReminder {
    static let enabledKey = "RemindersEnabled"
    private static let identifier = "whitehood.next-workout"
    
    /// По умолчанию напоминания включены (пользователь может выключить на вкладке «Ещё»).
    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }
    
    /// Планирует (или перепланирует) напоминание на день, когда снова можно тренироваться.
    /// - Parameters:
    ///   - lastWorkoutDay: номер дня программы последней тренировки (1...56)
    ///   - completedWorkouts: сколько тренировок уже записано
    static func schedule(lastWorkoutDay: Int, completedWorkouts: Int) {
        cancel()
        guard isEnabled,
              ProgramDefaults.hasProgram,
              completedWorkouts < ProgramMath.totalWorkouts else { return }
        
        // Тренировка снова доступна, когда dayNumber >= lastDay + 3,
        // день N начинается через (N-1)*24 ч после старта программы.
        let nextDay = lastWorkoutDay + 3
        guard nextDay <= ProgramMath.totalDays else { return }
        let start = ProgramDefaults.loadStartDate()
        var fireDate = start.addingTimeInterval(TimeInterval(nextDay - 1) * 86_400)
        fireDate = clampToDaytime(fireDate)
        guard fireDate > Date() else { return }
        
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error {
                AppLog.reminders.error("Authorization error: \(error.localizedDescription, privacy: .public)")
            }
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = L("Пора на тренировку!")
            content.body = L("Отдых закончился — сегодня можно выполнить тренировку №%@.", String(completedWorkouts + 1))
            content.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            center.add(request) { error in
                if let error {
                    AppLog.reminders.error("Schedule failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }
    
    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
    
    /// Не будим ночью: уведомления только с 10:00 до 21:00.
    private static func clampToDaytime(_ date: Date) -> Date {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: date)
        if hour < 10 {
            return cal.date(bySettingHour: 10, minute: 0, second: 0, of: date) ?? date
        }
        if hour >= 21 {
            let nextMorning = cal.date(byAdding: .day, value: 1, to: date) ?? date
            return cal.date(bySettingHour: 10, minute: 0, second: 0, of: nextMorning) ?? date
        }
        return date
    }
}
